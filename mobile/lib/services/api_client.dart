import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';

/// Every HTTP call goes through here: it adds the token, turns errors into
/// ApiException, and reacts when the server says the session is invalid.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const _storage = FlutterSecureStorage();
  static String get _tokenKey => 'auth_token_v2:${ApiConfig.baseUrl}';

  /// Set once in main.dart. Called when the server answers 401.
  void Function()? onUnauthorized;

  Future<String?> getToken() => _storage.read(key: _tokenKey);
  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<dynamic> get(
    String path, {
    Map<String, String>? query,
    bool redirectOn401 = true,
  }) => _send('GET', path, query: query, redirectOn401: redirectOn401);

  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) => _send('POST', path, body: body, auth: auth);

  Future<dynamic> patch(String path, Map<String, dynamic> body) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool auth = true,
    bool redirectOn401 = true,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path')
        .replace(queryParameters: query);
    final headers = {'Content-Type': 'application/json'};
    if (auth) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    final encoded = body == null ? null : jsonEncode(body);

    try {
      final response = await switch (method) {
        'GET' => http.get(uri, headers: headers),
        'POST' => http.post(uri, headers: headers, body: encoded),
        'PATCH' => http.patch(uri, headers: headers, body: encoded),
        'DELETE' => http.delete(uri, headers: headers),
        _ => throw ArgumentError('Unsupported method $method'),
      }.timeout(const Duration(seconds: 90));

      if (response.statusCode == 204) return null;
      final decoded = response.body.isEmpty ? null : jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      if (response.statusCode == 401 && auth) {
        await clearToken();
        if (redirectOn401) onUnauthorized?.call();
        throw const ApiException(
          'Your session has expired. Please sign in again.',
          status: 401,
        );
      }
      throw ApiException(
        _messageFrom(decoded, response.statusCode),
        status: response.statusCode,
      );
    } on http.ClientException {
      throw const ApiException(
        'Connection interrupted. Check your connection.',
      );
    } on SocketException {
      throw const ApiException(
        'Cannot reach the server. Check your connection.',
      );
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on FormatException {
      throw const ApiException('Unexpected response from the server.');
    }
  }

  String _messageFrom(dynamic decoded, int status) {
    if (decoded is Map) {
      final details = decoded['details'];
      if (details is List && details.isNotEmpty && details.first is Map) {
        return (details.first as Map)['message']?.toString() ??
            'Please check what you entered.';
      }
      if (decoded['error'] != null) return decoded['error'].toString();
    }
    return 'Something went wrong ($status)';
  }
}

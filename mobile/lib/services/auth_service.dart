import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/app_user.dart';
import 'api_exception.dart';

class AuthService {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'auth_token';

  /// Calls POST /auth/login. On success the token is saved in secure storage.
  Future<AppUser> login(String username, String password) async {
    try {
      final res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'username': username.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200) {
        await _storage.write(key: _tokenKey, value: body['token'] as String);
        return AppUser.fromJson(body['user'] as Map<String, dynamic>);
      }

      final message = res.statusCode == 400
          ? 'Please check what you entered.'
          : (body['error']?.toString() ?? 'Login failed');
      throw ApiException(message, status: res.statusCode);
    } on SocketException {
      throw const ApiException('Cannot reach the server. Check your connection.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on FormatException {
      throw const ApiException('Unexpected response from the server.');
    }
  }

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  /// Removes the saved token. Call this on logout.
  Future<void> logout() => _storage.delete(key: _tokenKey);
}

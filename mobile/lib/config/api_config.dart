import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiConfig {
  static const cloudBaseUrl = 'https://bhandaarx-api.onrender.com/api';

  static const _debugBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000/api',
  );

  static const _storage = FlutterSecureStorage();
  static const _key = 'api_base_url';

  static const canChangeServer = kDebugMode;
  static const showPublicRegistration = bool.fromEnvironment(
    'SHOW_PUBLIC_REGISTRATION',
    defaultValue: kDebugMode,
  );

  static String _current = kDebugMode ? _debugBaseUrl : cloudBaseUrl;

  static String get baseUrl => _current;

  static Future<void> load() async {
    if (!kDebugMode) return;

    final saved = await _storage.read(key: _key);

    if (saved != null && saved.isNotEmpty) {
      final valid = normalise(saved);

      if (valid != null) {
        _current = valid;
      }
    }
  }

  static String? normalise(String input) {
    var text = input.trim();

    if (text.isEmpty || text.contains(RegExp(r'\s'))) {
      return null;
    }

    if (!text.startsWith('http://') && !text.startsWith('https://')) {
      text = 'http://$text';
    }

    text = text.replaceAll(RegExp(r'/+$'), '');

    if (!text.endsWith('/api')) {
      text = '$text/api';
    }

    final uri = Uri.tryParse(text);

    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }

    return text;
  }

  static Future<void> save(String normalised) async {
    if (!canChangeServer) {
      throw StateError('Server configuration is restricted to debug builds.');
    }

    final valid = normalise(normalised);

    if (valid == null) {
      throw ArgumentError('Invalid server address.');
    }

    await _storage.write(key: _key, value: valid);

    _current = valid;
  }
}

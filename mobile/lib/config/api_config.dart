import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiConfig {
  // Built-in default: from --dart-define, or the emulator address.
  static const _builtIn = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000/api',
  );
  static const _storage = FlutterSecureStorage();
  static const _key = 'api_base_url';

  static String _current = _builtIn;

  /// The rest of the app keeps reading ApiConfig.baseUrl, so nothing else changes.
  static String get baseUrl => _current;

  /// Call once in main() before runApp, so a saved address is used from the first request.
  static Future<void> load() async {
    final saved = await _storage.read(key: _key);
    if (saved != null && saved.isNotEmpty) _current = saved;
  }

  /// "192.168.43.10:5000" becomes "http://192.168.43.10:5000/api". Returns null if invalid.
  static String? normalise(String input) {
    var text = input.trim();
    if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
    if (!text.startsWith('http://') && !text.startsWith('https://')) text = 'http://$text';
    text = text.replaceAll(RegExp(r'/+$'), '');
    if (!text.endsWith('/api')) text = '$text/api';
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host.isEmpty) return null;
    return text;
  }

  static Future<void> save(String normalised) async {
    _current = normalised;
    await _storage.write(key: _key, value: normalised);
  }
}


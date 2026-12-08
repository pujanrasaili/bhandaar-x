import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemeService {
  static const _storage = FlutterSecureStorage();
  static const _key = 'theme_mode';

  static final mode = ValueNotifier<ThemeMode>(ThemeMode.light);

  static Future<void> load() async {
    try {
      final saved = await _storage.read(key: _key);
      mode.value = saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      mode.value = ThemeMode.light;
    }
  }

  static Future<void> setDarkMode(bool enabled) async {
    await _storage.write(key: _key, value: enabled ? 'dark' : 'light');

    mode.value = enabled ? ThemeMode.dark : ThemeMode.light;
  }
}

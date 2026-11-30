class ApiConfig {
  // 10.0.2.2 is how the Android emulator reaches the laptop's localhost.
  // For a real phone: flutter run --dart-define=API_BASE_URL=http://<laptop-ip>:5000/api
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2',
  );
}

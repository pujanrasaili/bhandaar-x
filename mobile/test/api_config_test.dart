import 'package:bhandaarx/config/api_config.dart';
import 'package:bhandaarx/screens/login_screen.dart';
import 'package:bhandaarx/services/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const localUrl = 'http://10.0.2.2:5000/api';
  const cloudUrl = 'https://bhandaarx-api.onrender.com/api';

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await ApiConfig.save(localUrl);
  });

  test('Normalises a local server address', () {
    expect(
      ApiConfig.normalise('192.168.1.10:5000'),
      'http://192.168.1.10:5000/api',
    );
  });

  test('Preserves HTTPS and removes trailing slashes', () {
    expect(ApiConfig.normalise('$cloudUrl/'), cloudUrl);

    expect(ApiConfig.cloudBaseUrl, cloudUrl);
  });

  test('Rejects empty addresses and whitespace', () {
    expect(ApiConfig.normalise(''), isNull);
    expect(ApiConfig.normalise('bad server address'), isNull);
  });

  test('Rejects credentials, query strings and fragments', () {
    expect(ApiConfig.normalise('https://user:pass@example.com/api'), isNull);

    expect(ApiConfig.normalise('https://example.com/api?x=1'), isNull);

    expect(ApiConfig.normalise('https://example.com/api#section'), isNull);
  });

  test('Debug server configuration loads saved addresses', () async {
    FlutterSecureStorage.setMockInitialValues({'api_base_url': cloudUrl});

    await ApiConfig.load();

    expect(ApiConfig.canChangeServer, isTrue);
    expect(ApiConfig.baseUrl, cloudUrl);
  });

  test('Rejects invalid server configuration updates', () async {
    await expectLater(
      ApiConfig.save('invalid server address'),
      throwsArgumentError,
    );

    expect(ApiConfig.baseUrl, localUrl);
  });

  test('Legacy authentication tokens are not reused', () async {
    FlutterSecureStorage.setMockInitialValues({
      'auth_token': 'legacy-test-token',
    });

    expect(await ApiClient.instance.getToken(), isNull);
  });

  test('Authentication tokens are isolated by backend', () async {
    final client = ApiClient.instance;

    await client.saveToken('local-test-token');

    await ApiConfig.save(cloudUrl);
    expect(await client.getToken(), isNull);

    await client.saveToken('cloud-test-token');

    await ApiConfig.save(localUrl);
    expect(await client.getToken(), 'local-test-token');

    await client.clearToken();
    expect(await client.getToken(), isNull);

    await ApiConfig.save(cloudUrl);
    expect(await client.getToken(), 'cloud-test-token');
  });

  testWidgets('Registration visibility follows configuration', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(
      find.text('Register Your Business'),
      ApiConfig.showPublicRegistration ? findsOneWidget : findsNothing,
    );
  });
}

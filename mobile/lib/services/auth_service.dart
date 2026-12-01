import '../models/app_user.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'session.dart';

class AuthService {
  final _api = ApiClient.instance;

  Future<AppUser> login(String username, String password) async {
    final body = await _api.post(
      '/auth/login',
      {'username': username.trim(), 'password': password},
      auth: false, // a wrong password must not trigger the "session expired" logic
    ) as Map<String, dynamic>;

    await _api.saveToken(body['token'] as String);
    final user = AppUser.fromJson(body['user'] as Map<String, dynamic>);
    Session.user = user;
    return user;
  }

  /// Returns the user if a valid token is stored, otherwise null.
  Future<AppUser?> restoreSession() async {
    if (await _api.getToken() == null) return null;
    try {
      final body = await _api.get('/auth/me', redirectOn401: false) as Map<String, dynamic>;
      final user = AppUser.fromJson(body['user'] as Map<String, dynamic>);
      Session.user = user;
      return user;
    } on ApiException catch (e) {
      if (e.status == 401) return null; // token was invalid and has been cleared
      rethrow;
    }
  }

  Future<void> logout() async {
    await _api.clearToken();
    Session.user = null;
  }
}

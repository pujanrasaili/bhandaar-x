import '../models/app_user.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'session.dart';

class AuthService {
  final _api = ApiClient.instance;

  // Save the authenticated user's session.
  Future<AppUser> _saveSession(Map<String, dynamic> body) async {
    final user = AppUser.fromJson(body['user'] as Map<String, dynamic>);

    await _api.saveToken(body['token'] as String);
    Session.user = user;

    return user;
  }

  // Sign in to an existing account.
  Future<AppUser> login(String username, String password) async {
    final body = await _api.post('/auth/login', {
      'username': username.trim(),
      'password': password,
    }, auth: false) as Map<String, dynamic>;

    return _saveSession(body);
  }

  // Register a new business and its owner.
  Future<AppUser> registerShop({
    required String shopName,
    required String fullName,
    required String username,
    required String password,
    String? shopAddress,
    String? shopPhone,
  }) async {
    final body = await _api.post('/auth/register-shop', {
      'shopName': shopName.trim(),
      'fullName': fullName.trim(),
      'username': username.trim(),
      'password': password,
      if (shopAddress != null) 'shopAddress': shopAddress.trim(),
      if (shopPhone != null) 'shopPhone': shopPhone.trim(),
    }, auth: false) as Map<String, dynamic>;

    return _saveSession(body);
  }

  // Change the password and clear the old session.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.post('/auth/change-password', {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });

    await logout();
  }

  // Restore an existing session when the app starts.
  Future<AppUser?> restoreSession() async {
    if (await _api.getToken() == null) {
      Session.user = null;
      return null;
    }

    try {
      final body = await _api.get(
        '/auth/me',
        redirectOn401: false,
      ) as Map<String, dynamic>;

      final user = AppUser.fromJson(body['user'] as Map<String, dynamic>);

      Session.user = user;
      return user;
    } on ApiException catch (e) {
      if (e.status == 401) {
        Session.user = null;
        return null;
      }

      rethrow;
    }
  }

  // Sign out and remove the saved session.
  Future<void> logout() async {
    await _api.clearToken();
    Session.user = null;
  }
}

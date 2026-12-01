import '../models/app_user.dart';

/// Holds the signed-in user while the app is running.
class Session {
  static AppUser? user;
  static bool get isAdmin => user?.isAdmin ?? false;
}

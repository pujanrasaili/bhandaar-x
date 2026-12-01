import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';

/// Central list of named routes.
class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const adminDashboard = '/admin';
  static const staffDashboard = '/staff';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashScreen(),
        login: (_) => const LoginScreen(),
        adminDashboard: (_) => const HomeShell(isAdmin: true),
        staffDashboard: (_) => const HomeShell(isAdmin: false),
      };
}

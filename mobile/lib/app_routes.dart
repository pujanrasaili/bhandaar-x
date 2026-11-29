import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/staff_dashboard_screen.dart';

/// Central list of named routes, so screens never hard-code route strings.
class AppRoutes {
  static const login = '/login';
  static const adminDashboard = '/admin';
  static const staffDashboard = '/staff';

  static Map<String, WidgetBuilder> get routes => {
    login: (_) => const LoginScreen(),
    adminDashboard: (_) => const AdminDashboardScreen(),
    staffDashboard: (_) => const StaffDashboardScreen(),
  };
}
import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// Shown for a moment at start-up while we check for a saved login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _decide();
  }

  Future<void> _decide() async {
    var route = AppRoutes.login;
    try {
      final user = await AuthService().restoreSession();
      if (user != null) {
        route = user.isAdmin ? AppRoutes.adminDashboard : AppRoutes.staffDashboard;
      }
    } on ApiException {
      // Server unreachable: fall back to the login screen
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('BhandaarX',
                style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
            SizedBox(height: 24),
            CircularProgressIndicator(color: AppColors.teal),
          ],
        ),
      ),
    );
  }
}

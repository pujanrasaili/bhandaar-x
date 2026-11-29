import 'package:flutter/material.dart';
import '../app_routes.dart';
import '../theme/app_theme.dart';

/// Placeholder. The real form and validation come in Issue #5.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'BhandaarX',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Login form coming in Issue #5',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacementNamed(
                    context, AppRoutes.adminDashboard),
                child: const Text('Preview Admin Dashboard'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacementNamed(
                    context, AppRoutes.staffDashboard),
                child: const Text('Preview Staff Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
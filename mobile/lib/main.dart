import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'app_routes.dart';

void main() => runApp(const BhandaarXApp());

class BhandaarXApp extends StatelessWidget {
  const BhandaarXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BhandaarX',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.login,
      routes: AppRoutes.routes,
    );
  }
}

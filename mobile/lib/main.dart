import 'package:flutter/material.dart';

import 'app_routes.dart';
import 'config/api_config.dart';
import 'services/api_client.dart';
import 'theme/app_theme.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.load();
  // If the server rejects our token anywhere in the app, go back to login.
  ApiClient.instance.onUnauthorized = () {
    navigatorKey.currentState?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  };
  runApp(const BhandaarXApp());
}

class BhandaarXApp extends StatelessWidget {
  const BhandaarXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BhandaarX',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: navigatorKey,
      initialRoute: AppRoutes.splash,
      routes: AppRoutes.routes,
    );
  }
}


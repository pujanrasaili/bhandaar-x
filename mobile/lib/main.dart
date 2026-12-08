import 'package:flutter/material.dart';

import 'app_routes.dart';
import 'config/api_config.dart';
import 'services/api_client.dart';
import 'services/session.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await ApiConfig.load();
  await ThemeService.load();

  ApiClient.instance.onUnauthorized = () {
    Session.user = null;

    navigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.login,
      (_) => false,
    );
  };

  runApp(const BhandaarXApp());
}

class BhandaarXApp extends StatelessWidget {
  const BhandaarXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.mode,
      builder: (context, mode, child) {
        return MaterialApp(
          title: 'BhandaarX',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          navigatorKey: navigatorKey,
          initialRoute: AppRoutes.splash,
          routes: AppRoutes.routes,
        );
      },
    );
  }
}

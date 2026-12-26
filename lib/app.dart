import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import 'core/constants/app_constants.dart';
import 'di/app_module.dart';
import 'features/auth/data/auth_session.dart';
import 'navigation/app_router.dart';
import 'theme/theme_controller.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final GoRouter _router = createRouter(
    appContainer.resolve<AuthSession>(),
  );

  late final ThemeController _theme = appContainer.resolve<ThemeController>();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _theme,
      builder: (context, _) => MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: _theme.lightTheme.toThemeData(),
        darkTheme: _theme.darkTheme.toThemeData(),
        themeMode: _theme.mode,
        routerConfig: _router,
        // With no fixed theme it follows the system light/dark and
        // high-contrast settings.
        builder: (context, child) => SyzygyThemeProvider(
          theme: _theme.fixedTheme,
          lightTheme: _theme.lightTheme,
          darkTheme: _theme.darkTheme,
          child: child!,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import 'config/app_server.dart';
import 'core/constants/app_constants.dart';
import 'demo/demo_badge.dart';
import 'di/app_module.dart';
import 'features/auth/data/auth_session.dart';
import 'navigation/app_router.dart';
import 'theme/appearance_controller.dart';

/// Starts over, with no screen or state kept, when Demo mode changes.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: appGeneration,
    builder: (context, generation, _) => _Shell(key: ValueKey(generation)),
  );
}

class _Shell extends StatefulWidget {
  const _Shell({super.key});

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  final _router = createRouter(appContainer.resolve<AuthSession>());
  final _appearance = appContainer.resolve<AppearanceController>();
  final _isDemo = appContainer.resolve<AppServer>().isDemo;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Feeds Core's tracker, so features can observe it without Flutter.
    final tracker = appContainer.resolve<AppLifecycleTracker>();
    void forward(AppLifecycleState state) => tracker.transition(switch (state) {
      AppLifecycleState.resumed => SyzygyAppLifecycleState.active,
      AppLifecycleState.inactive => SyzygyAppLifecycleState.inactive,
      AppLifecycleState.hidden ||
      AppLifecycleState.paused => SyzygyAppLifecycleState.background,
      AppLifecycleState.detached => SyzygyAppLifecycleState.terminated,
    });
    final current = WidgetsBinding.instance.lifecycleState;
    if (current != null) forward(current);
    _lifecycle = AppLifecycleListener(onStateChange: forward);
    if (demoModeNotSaved) {
      demoModeNotSaved = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _tellNotSaved());
    }
  }

  void _tellNotSaved() {
    final context = _router.routerDelegate.navigatorKey.currentContext;
    if (context == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      AppSnackbar.build(
        context,
        message: 'Demo mode could not be changed. Please try again.',
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _appearance,
      builder: (context, _) => MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: SyzygyTheme.defaultTheme.toThemeData(),
        darkTheme: SyzygyTheme.dark.toThemeData(),
        themeMode: _appearance.mode,
        routerConfig: _router,
        // With no fixed theme it follows the system light/dark and
        // high-contrast settings.
        builder: (context, child) => SyzygyThemeProvider(
          theme: switch (_appearance.mode) {
            ThemeMode.system => null,
            ThemeMode.light => SyzygyTheme.defaultTheme,
            ThemeMode.dark => SyzygyTheme.dark,
          },
          child: _isDemo ? DemoBadgeFrame(child: child!) : child!,
        ),
      ),
    );
  }
}

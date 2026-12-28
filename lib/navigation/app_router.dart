import 'package:go_router/go_router.dart';

import '../features/auth/data/auth_session.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/features/presentation/features_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/settings/settings_screen.dart';
import '../showcase/ai/ai_showcase_screen.dart';
import '../showcase/core/core_showcase_screen.dart';
import '../showcase/foundation/foundation_showcase_screen.dart';
import '../showcase/services/services_showcase_screen.dart';
import '../showcase/ui/ui_showcase_screen.dart';

/// Route paths.
abstract final class AppRoutes {
  static const home = '/';
  static const login = '/login';
  static const settings = '/settings';
  static const features = '/features';
  static const foundationShowcase = '/showcase/foundation';
  static const coreShowcase = '/showcase/core';
  static const servicesShowcase = '/showcase/services';
  static const uiShowcase = '/showcase/ui';
  static const aiShowcase = '/showcase/ai';
}

/// The router redirects whenever [session] changes, so screens never navigate
/// on login or logout themselves.
GoRouter createRouter(AuthSession session) => GoRouter(
  initialLocation: AppRoutes.home,
  refreshListenable: session,
  redirect: (context, state) {
    final onLogin = state.matchedLocation == AppRoutes.login;
    if (!session.isSignedIn) return onLogin ? null : AppRoutes.login;
    return onLogin ? AppRoutes.home : null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
      routes: [
        GoRoute(
          path: 'features',
          builder: (context, state) => const FeaturesScreen(),
        ),
        GoRoute(
          path: 'showcase/foundation',
          builder: (context, state) => const FoundationShowcaseScreen(),
        ),
        GoRoute(
          path: 'showcase/core',
          builder: (context, state) => const CoreShowcaseScreen(),
        ),
        GoRoute(
          path: 'showcase/services',
          builder: (context, state) => const ServicesShowcaseScreen(),
        ),
        GoRoute(
          path: 'showcase/ui',
          builder: (context, state) => const UiShowcaseScreen(),
        ),
        GoRoute(
          path: 'showcase/ai',
          builder: (context, state) => const AiShowcaseScreen(),
        ),
        GoRoute(
          path: 'settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),
  ],
);

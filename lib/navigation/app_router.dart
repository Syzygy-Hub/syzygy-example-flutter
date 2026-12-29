import 'package:go_router/go_router.dart';

import '../features/activity/presentation/activity_screen.dart';
import '../features/assistant/presentation/assistant_screen.dart';
import '../features/auth/data/auth_session.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/settings/ai_settings_screen.dart';
import '../features/settings/settings_screen.dart';
import '../showcase/ai/ai_showcase_screen.dart';
import '../showcase/core/core_showcase_screen.dart';
import '../showcase/foundation/foundation_showcase_screen.dart';
import '../showcase/services/services_showcase_screen.dart';
import '../showcase/showcase_screen.dart';
import '../showcase/together/together_screen.dart';
import '../showcase/ui/ui_showcase_screen.dart';

/// Route paths.
abstract final class AppRoutes {
  static const home = '/';
  static const activity = '/activity';
  static const assistant = '/assistant';
  static const settings = '/settings';
  static const aiSettings = '/settings/ai';
  static const showcase = '/showcase';
  static const together = '/showcase/together';
  static const foundationShowcase = '/showcase/foundation';
  static const coreShowcase = '/showcase/core';
  static const servicesShowcase = '/showcase/services';
  static const uiShowcase = '/showcase/ui';
  static const aiShowcase = '/showcase/ai';

  static const login = '/login';

  /// Settings opened from the sign-in screen. Everything under [login] can be
  /// reached signed out, and only then.
  static const loginSettings = '/login/settings';
  static const loginAiSettings = '/login/settings/ai';
}

/// The router redirects whenever [session] changes, so screens never navigate
/// on sign-in or sign-out themselves.
GoRouter createRouter(AuthSession session) => GoRouter(
  initialLocation: AppRoutes.home,
  refreshListenable: session,
  redirect: (context, state) {
    final signedOutArea = state.matchedLocation.startsWith(AppRoutes.login);
    if (session.isSignedIn == signedOutArea) {
      return session.isSignedIn ? AppRoutes.home : AppRoutes.login;
    }
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
      routes: [_settingsRoute()],
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
      routes: [
        GoRoute(
          path: 'activity',
          builder: (context, state) => const ActivityScreen(),
        ),
        _settingsRoute(),
        GoRoute(
          path: 'assistant',
          builder: (context, state) => const AssistantScreen(),
        ),
        GoRoute(
          path: 'showcase',
          builder: (context, state) => const ShowcaseScreen(),
          routes: [
            GoRoute(
              path: 'together',
              builder: (context, state) => const TogetherScreen(),
            ),
            GoRoute(
              path: 'foundation',
              builder: (context, state) => const FoundationShowcaseScreen(),
            ),
            GoRoute(
              path: 'core',
              builder: (context, state) => const CoreShowcaseScreen(),
            ),
            GoRoute(
              path: 'services',
              builder: (context, state) => const ServicesShowcaseScreen(),
            ),
            GoRoute(
              path: 'ui',
              builder: (context, state) => const UiShowcaseScreen(),
            ),
            GoRoute(
              path: 'ai',
              builder: (context, state) => const AiShowcaseScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

/// Settings, below both the sign-in screen and Home.
GoRoute _settingsRoute() => GoRoute(
  path: 'settings',
  builder: (context, state) => const SettingsScreen(),
  routes: [
    GoRoute(path: 'ai', builder: (context, state) => const AiSettingsScreen()),
  ],
);

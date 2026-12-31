import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart'
    show AnalyticsProvider, ConnectivityProvider, Refreshing, StorageProvider;
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

import '../config/app_config.dart';
import '../config/app_server.dart';
import '../core/api_client.dart';
import '../core/app_preferences.dart';
import '../core/crash_reporting.dart';
import '../core/log_analytics.dart';
import '../core/prefixed_secure_store.dart';
import '../core/secure_store.dart';
import '../demo/demo_backend.dart';
import '../features/activity/data/activity_repository.dart';
import '../features/assistant/data/ai_settings_store.dart';
import '../features/assistant/data/assistant_configuration.dart';
import '../features/assistant/presentation/assistant_chat.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/auth_session.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/home/data/user_repository.dart';
import '../theme/appearance_controller.dart';

SyzygyContainer _container = SyzygyContainer();

/// The app-wide DI container.
SyzygyContainer get appContainer => _container;

/// One resolver per registration, in registration order, so tests can check
/// that everything resolves.
List<Object Function()> registeredResolvers = [];

/// Goes up when the dependencies were built again. `App` then starts over.
final ValueNotifier<int> appGeneration = ValueNotifier(0);

/// Set when a new Demo mode value could not be saved. `App` tells the user and
/// sets it back.
bool demoModeNotSaved = false;

/// The same one for the whole run: the crash handlers hold on to it.
const CrashReporter _crashReporter = NoOpCrashReporter();

const _demoPrefix = 'demo.';

typedef _Dependencies = ({
  SyzygyContainer container,
  List<Object Function()> resolvers,
});

Future<void>? _initialization;
Future<void>? _switching;
late Future<_Dependencies> Function() _build;
late StorageProvider _demoStorage;

/// Registers every dependency, then restores the saved session. Await it before
/// showing the first screen. Later calls return the same future.
///
/// The arguments replace the platform defaults in tests.
Future<void> initDI({
  AppConfig? config,
  SecureStoreAdapter? secureStore,
  HttpTransport? transport,
  StorageProvider? preferences,
  Duration demoDelay = DemoBackend.defaultDelay,
  AITransport? aiTransport,
}) => _initialization ??= () async {
  final appConfig = config ?? AppConfig.fromEnvironment();
  final appPreferences = AppPreferences(
    preferences ?? SharedPreferencesStorage(),
  );
  final store = secureStore ?? const FlutterSecureStoreAdapter();
  _demoStorage = SecureStorageProvider(
    adapter: PrefixedSecureStore(store, _demoPrefix),
  );
  _build = () => _buildDependencies(
    appConfig,
    store,
    transport,
    appPreferences,
    demoDelay,
    aiTransport,
  );
  _use(await _build());
}();

/// Turns Demo mode on or off and builds the dependencies again for it. A call
/// while one is running joins it.
///
/// The demo session is removed before the choice is saved, and it has storage
/// names of its own, so stopping at any point never leaves it usable with Demo
/// mode off. A real session is kept for when Demo mode is off again.
Future<void> switchDemoMode({required bool on}) =>
    _switching ??= _switchDemoMode(on).whenComplete(() => _switching = null);

Future<void> _switchDemoMode(bool on) async {
  final old = _container;
  final auth = old.resolve<TokenAuthProvider>();
  final logger = old.resolve<Logger>();

  // A refresh may replace the real refresh token: let it be saved.
  if (auth.state is Refreshing) await auth.refreshToken();
  old.resolve<HttpNetworkClient>().dispose();
  if (old.resolve<AppServer>().isDemo) {
    auth.signOut();
  }
  await auth.flush();
  try {
    // Also when turning it on: removing the last demo session may have failed.
    await _demoStorage.clear();
  } catch (error) {
    logger.error('Could not clear the demo data', error: error);
  }
  try {
    await old.resolve<AppPreferences>().setDemoMode(on);
  } catch (error) {
    // The mode then stays what it was.
    demoModeNotSaved = true;
    logger.error('Could not save Demo mode', error: error);
  }

  _use(await _build());
  appGeneration.value++;
  _dispose(old);
}

void _use(_Dependencies built) {
  _container = built.container;
  registeredResolvers = built.resolvers;
}

Future<_Dependencies> _buildDependencies(
  AppConfig appConfig,
  SecureStoreAdapter secureStore,
  HttpTransport? transport,
  AppPreferences preferences,
  Duration demoDelay,
  AITransport? aiTransport,
) async {
  final container = SyzygyContainer();
  final resolvers = <Object Function()>[];
  final server = AppServer(appConfig, isDemo: await preferences.isDemoMode());
  final appearance = await preferences.appearance();

  void register<T extends Object>(T Function(SyzygyContainer) factory) {
    container.register<T>(Lifetime.singleton, factory);
    resolvers.add(() => container.resolve<T>());
  }

  // Logging, configuration and crash reporting.
  register<Logger>((_) {
    final logger = Logger();
    // Release builds log nothing.
    if (kDebugMode) logger.addDestination(ConsoleLogDestination());
    return logger;
  });
  register<AppConfig>((_) => appConfig);
  register<AppServer>((_) => server);
  register<CrashReporter>((_) => _crashReporter);

  // Settings.
  register<AppPreferences>((_) => preferences);
  register<AppearanceController>(
    (c) => AppearanceController(appearance, preferences, c.resolve<Logger>()),
  );

  // Services. In Demo mode no real transport exists, whatever the address.
  register<SecureStoreAdapter>(
    (_) => server.isDemo
        ? PrefixedSecureStore(secureStore, _demoPrefix)
        : secureStore,
  );
  register<StorageProvider>(
    (c) => SecureStorageProvider(
      adapter: c.resolve<SecureStoreAdapter>(),
      logger: c.resolve<Logger>(),
    ),
  );
  register<HttpNetworkClient>(
    (c) => HttpNetworkClient(
      transport: server.isDemo ? DemoBackend(delay: demoDelay) : transport,
      logger: c.resolve<Logger>(),
    ),
  );
  register<TokenAuthProvider>(
    (c) => TokenAuthProvider(
      storage: c.resolve<StorageProvider>(),
      refreshClient: c.resolve<HttpNetworkClient>(),
      // Debug builds may use http, which must never carry the refresh token.
      refreshConfig: server.isSecure
          ? TokenRefreshConfig(endpoint: '${server.baseUrl}/auth/refresh')
          : null,
      logger: c.resolve<Logger>(),
    ),
  );
  // Use this client for API calls that need the signed-in user.
  register<AuthenticatedNetworkClient>((c) {
    final host = Uri.parse(server.baseUrl).host;
    return AuthenticatedNetworkClient(
      c.resolve<HttpNetworkClient>(),
      c.resolve<TokenAuthProvider>(),
      [if (host.isNotEmpty) host],
    );
  });
  // Stays `unknown` until the app's own detector calls `report`.
  register<ReportedConnectivityProvider>((_) => ReportedConnectivityProvider());
  register<ConnectivityProvider>(
    (c) => c.resolve<ReportedConnectivityProvider>(),
  );
  register<AnalyticsProvider>((c) => LogAnalyticsProvider(c.resolve<Logger>()));

  // Core.
  register<EventBus>(
    (c) => EventBus(
      onHandlerError: (error, event) =>
          c.resolve<Logger>().error('Event handler failed', error: error),
    ),
  );
  register<ConfigRegistry>(
    (_) => ConfigRegistry(
      environment:
          appConfig.isDebugBuild && appConfig.environment == AppEnvironment.dev
          ? SyzygyEnvironment.debug
          : SyzygyEnvironment.production,
    ),
  );
  register<InMemoryFeatureFlagProvider>((_) => InMemoryFeatureFlagProvider());
  register<DefaultScheduler>((_) => DefaultScheduler());
  register<AppLifecycleTracker>((_) => AppLifecycleTracker());
  register<SyzygyRouter>((_) => SyzygyRouter());

  // AI: a fake provider that needs no key and sends nothing.
  register<LLMProvider>((_) => const FakeLLMProvider());
  register<NamespacedMemoryManager>((_) => InMemoryMemoryManager());

  // Features.
  register<ApiClient>(
    (c) => ApiClient(c.resolve<AuthenticatedNetworkClient>(), server),
  );
  register<AuthRepository>(
    (c) => AuthRepositoryImpl(
      server: server,
      client: c.resolve<HttpNetworkClient>(),
      authProvider: c.resolve<TokenAuthProvider>(),
    ),
  );
  register<AuthSession>(
    (c) => AuthSession(
      c.resolve<TokenAuthProvider>(),
      isConfigured: server.isConfigured,
    ),
  );
  register<UserRepository>((c) => UserRepository(c.resolve<ApiClient>()));
  register<ActivityRepository>(
    (c) => ActivityRepository(c.resolve<ApiClient>()),
  );

  // The assistant. Its settings and keys are the same in either mode.
  register<AssistantConfiguration>(
    (c) => AssistantConfiguration(
      isDemoMode: server.isDemo,
      store: AiSettingsStore(
        settings: preferences.storage,
        keys: SecureStorageProvider(
          adapter: PrefixedSecureStore(secureStore, 'ai.'),
          logger: c.resolve<Logger>(),
        ),
      ),
      demoProvider: c.resolve<LLMProvider>(),
      transport: aiTransport,
    ),
  );
  register<AssistantChat>((c) {
    final configuration = c.resolve<AssistantConfiguration>();
    final chat = AssistantChat(
      configuration,
      c.resolve<AppearanceController>().setMode,
    );
    configuration.onProviderChange = chat.clear;
    return chat;
  });

  await container.resolve<AssistantConfiguration>().load();
  final session = container.resolve<AuthSession>();
  await session.restore();
  // Screens drop their own state when the router closes them on sign-out.
  session.addListener(() {
    if (session.isSignedIn) return;
    container.resolve<AssistantChat>().clear();
    unawaited(container.resolve<NamespacedMemoryManager>().clear());
  });
  return (container: container, resolvers: resolvers);
}

void _dispose(SyzygyContainer container) {
  container.resolve<AuthSession>().dispose();
  container.resolve<AssistantChat>().dispose();
  container.resolve<AssistantConfiguration>().dispose();
  container.resolve<AppearanceController>().dispose();
  container.resolve<TokenAuthProvider>().dispose();
  container.resolve<HttpNetworkClient>().dispose();
  container.resolve<ReportedConnectivityProvider>().dispose();
  container.resolve<EventBus>().dispose();
  container.dispose();
}

/// Disposes everything registered so that [initDI] starts clean. For tests.
Future<void> resetDI() async {
  if (_initialization != null) _dispose(_container);
  _container = SyzygyContainer();
  registeredResolvers = [];
  _initialization = null;
}

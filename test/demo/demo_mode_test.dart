import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/config/app_server.dart';
import 'package:syzygy_example/demo/demo_backend.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/activity/data/activity_repository.dart';
import 'package:syzygy_example/features/auth/data/auth_session.dart';
import 'package:syzygy_example/features/auth/domain/auth_repository.dart';
import 'package:syzygy_example/features/home/data/user_repository.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../support/app_harness.dart';
import '../support/fake_server.dart';
import '../support/fakes.dart';

/// Writes down what happens to the secure store and the settings, in order.
class _Journal {
  final events = <String>[];
}

class _JournalStore extends FakeSecureStore {
  _JournalStore(this._journal);

  final _Journal _journal;
  bool failDeletes = false;

  @override
  Future<void> delete(String key) async {
    if (failDeletes) throw StateError('locked');
    _journal.events.add('delete $key');
    await super.delete(key);
  }
}

class _JournalSettings extends MockStorageProvider {
  _JournalSettings(this._journal);

  final _Journal _journal;
  bool failWrites = false;

  @override
  Future<void> set<T>(T value, StorageKey<T> key) async {
    if (failWrites) throw StateError('full');
    _journal.events.add('save ${key.identifier}=$value');
    await super.set(value, key);
  }
}

void main() {
  const address = 'https://api.example.com';
  late _Journal journal;
  late _JournalStore store;
  late _JournalSettings settings;
  late FakeServer server;

  setUp(() {
    journal = _Journal();
    store = _JournalStore(journal);
    settings = _JournalSettings(journal);
    server = FakeServer();
  });
  tearDown(resetDI);

  Future<void> start([String apiBaseUrl = address]) => initDI(
    config: AppConfig(apiBaseUrl: apiBaseUrl),
    secureStore: store,
    transport: server,
    preferences: settings,
    demoDelay: Duration.zero,
  );
  bool isDemo() => appContainer.resolve<AppServer>().isDemo;
  bool signedIn() => appContainer.resolve<AuthSession>().isSignedIn;
  Future<void> login(String email, String password) => appContainer
      .resolve<AuthRepository>()
      .login(email: email, password: password);
  Future<void> demoLogin() => login(DemoBackend.email, DemoBackend.password);

  test(
    'a first start is in Demo mode, and so is an unreadable value',
    () async {
      await start();
      expect(isDemo(), isTrue);
      await resetDI();

      settings.setEncoded('demo_mode', 'maybe');
      await start();
      expect(isDemo(), isTrue);
    },
  );

  test('no request leaves the app, also with a real address set', () async {
    await start();
    await demoLogin();
    expect(
      (await appContainer.resolve<UserRepository>().me()).name,
      'Demo User',
    );
    final page = await appContainer.resolve<ActivityRepository>().page(1);
    expect(page.items, hasLength(20));
    await expectLater(
      appContainer.resolve<HttpNetworkClient>().get(
        '${DemoBackend.baseUrl}/other',
      ),
      throwsA(
        isA<HttpNetworkError>().having((e) => e.statusCode, 'status', 404),
      ),
    );
    await appContainer.resolve<TokenAuthProvider>().refresh();
    await appContainer.resolve<AuthRepository>().logout();

    expect(server.requests, isEmpty);
  });

  test('the demo session survives a restart', () async {
    await start();
    await demoLogin();
    await resetDI();
    await start();

    expect(signedIn(), isTrue);
    expect(
      (await appContainer.resolve<UserRepository>().me()).name,
      'Demo User',
    );
  });

  test('turning it off removes the demo session, then saves', () async {
    await start();
    await demoLogin();
    expect(store.values.keys, everyElement(startsWith('demo.')));
    final oldClient = appContainer.resolve<HttpNetworkClient>();
    journal.events.clear();
    final generation = appGeneration.value;

    await switchDemoMode(on: false);

    expect(isDemo(), isFalse);
    expect(signedIn(), isFalse);
    expect(store.values, isEmpty);
    expect(settings.storage['demo_mode'], 'false');
    expect(journal.events, contains('delete demo.auth.accessToken'));
    expect(journal.events, contains('delete demo.auth.refreshToken'));
    expect(journal.events.last, 'save demo_mode=false');
    expect(appGeneration.value, generation + 1);
    await expectLater(
      oldClient.get(address),
      throwsA(
        isA<HttpNetworkError>().having(
          (e) => e.code,
          'code',
          SyzygyErrorCode.cancelled,
        ),
      ),
    );
  });

  test('a demo session is not used with Demo mode off', () async {
    await start();
    await demoLogin();
    await resetDI();
    // As if the app had stopped before the tokens were removed.
    settings.setEncoded('demo_mode', 'false');
    await start();

    expect(signedIn(), isFalse);
  });

  test('a failing secure store or settings do not mix the modes', () async {
    await start();
    await demoLogin();
    store.failDeletes = true;
    await switchDemoMode(on: false);
    expect(isDemo(), isFalse);
    expect(signedIn(), isFalse);

    settings.failWrites = true;
    await switchDemoMode(on: true);
    expect(isDemo(), isFalse);
  });

  test('the real session is kept while Demo mode is on', () async {
    settings.setEncoded('demo_mode', 'false');
    await start();
    await login('user@example.com', 'secret');
    final real = Map.of(store.values);

    await switchDemoMode(on: true);
    expect(isDemo(), isTrue);
    expect(signedIn(), isFalse);
    await demoLogin();
    expect(store.values['auth.accessToken'], real['auth.accessToken']);
    server.requests.clear();

    await switchDemoMode(on: false);
    expect(signedIn(), isTrue);
    expect(store.values, real);
    expect((await appContainer.resolve<UserRepository>().me()).name, 'Sam');
  });

  test('turning it on removes a leftover demo session', () async {
    await start();
    await demoLogin();
    store.failDeletes = true;
    await switchDemoMode(on: false);
    store.failDeletes = false;
    expect(store.values.keys, contains('demo.auth.accessToken'));

    await switchDemoMode(on: true);
    expect(isDemo(), isTrue);
    expect(signedIn(), isFalse);
    expect(store.values, isEmpty);
  });

  test('a real session waits while there is no server address', () async {
    settings.setEncoded('demo_mode', 'false');
    await start();
    await login('user@example.com', 'secret');
    await resetDI();
    await start('');
    expect(signedIn(), isFalse);
    await resetDI();
    await start();
    expect(signedIn(), isTrue);
  });

  test('sign-out clears the AI memory', () async {
    await start();
    await demoLogin();
    await pumpEventQueue();
    final memory = appContainer.resolve<NamespacedMemoryManager>();
    await memory.add(
      const MemoryEntry(
        type: 'note',
        id: '1',
        content: 'note',
        timestamp: SyzygyTimestamp(1),
      ),
    );
    await appContainer.resolve<AuthRepository>().logout();
    await pumpEventQueue();

    expect(await memory.retrieve('', 10), isEmpty);
  });

  group('on screen', () {
    testWidgets('a choice that cannot be saved is said, and nothing changes', (
      tester,
    ) async {
      settings.failWrites = true;
      await startDemoApp(tester, signedIn: true, settings: settings);
      await tapText(tester, 'Settings');
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tapText(tester, 'Turn off');

      expect(
        find.text('Demo mode could not be changed. Please try again.'),
        findsOneWidget,
      );
      expect(isDemo(), isTrue);
      expect(signedIn(), isFalse);
      expect(find.byType(Badge), findsOneWidget);
      expect(demoModeNotSaved, isFalse);
    });

    testWidgets('the badge has its own space on every screen', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.padding = const FakeViewPadding(top: 90);
      addTearDown(tester.view.reset);
      await startDemoApp(tester);

      void expectBadge(Finder below) {
        expect(find.bySemanticsLabel('Demo mode is on'), findsOneWidget);
        final badge = tester.getRect(find.byType(Badge));
        expect(badge.top, greaterThanOrEqualTo(30));
        expect(tester.getRect(below).top, greaterThanOrEqualTo(badge.bottom));
      }

      expectBadge(find.byType(Scaffold));
      final text = tester.renderObject<RenderParagraph>(find.text('Demo')).text;
      expect(text.style?.decoration, isNot(TextDecoration.underline));
      await tapText(tester, 'Settings');
      expectBadge(find.byType(SyzygyAppBar));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expectBadge(find.byType(Dialog));
      semantics.dispose();
    });

    testWidgets('Cancel keeps Demo mode, Turn off leaves it', (tester) async {
      await startDemoApp(tester, signedIn: true, settings: settings);
      await tapText(tester, 'Settings');

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text('Turn off Demo mode?'), findsOneWidget);
      expect(
        find.text('You will be signed out and the demo data is cleared.'),
        findsOneWidget,
      );
      await tapText(tester, 'Cancel');
      expect(isDemo(), isTrue);
      expect(signedIn(), isTrue);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tapText(tester, 'Turn off');
      expect(find.byType(Badge), findsNothing);
      expect(find.text('Use the demo account'), findsNothing);
      expect(find.widgetWithText(PrimaryButton, 'Sign in'), findsOneWidget);

      // Said at once, and after an attempt.
      expect(find.text('API base URL not configured'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, DemoBackend.email);
      await tester.enterText(fields.last, DemoBackend.password);
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      expect(find.text('API base URL not configured'), findsOneWidget);

      // Turning it on asks nothing.
      await tapText(tester, 'Settings');
      expect(find.text('Not configured'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.byType(Badge), findsOneWidget);
      expect(find.text('Use the demo account'), findsOneWidget);
    });
  });
}

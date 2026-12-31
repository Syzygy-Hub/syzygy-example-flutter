import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_example/app.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/demo/demo_backend.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/auth/domain/auth_repository.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

import 'fake_server.dart';
import 'fakes.dart';

/// In-memory settings. Null means that Demo mode was never set.
MockStorageProvider preferences({bool? demoMode}) {
  final storage = MockStorageProvider();
  if (demoMode != null) storage.setEncoded('demo_mode', '$demoMode');
  return storage;
}

/// Shows the app as on a first start: in Demo mode, unless [settings] says no.
Future<void> startDemoApp(
  WidgetTester tester, {
  bool signedIn = false,
  AppConfig? config,
  SecureStoreAdapter? secureStore,
  HttpTransport? transport,
  StorageProvider? settings,
  AITransport? ai,
}) async {
  addTearDown(resetDI);
  await initDI(
    config: config ?? AppConfig(),
    secureStore: secureStore ?? FakeSecureStore(),
    transport: transport ?? RecordingTransport(),
    preferences: settings ?? preferences(),
    demoDelay: Duration.zero,
    aiTransport: ai,
  );
  if (signedIn) {
    await appContainer.resolve<AuthRepository>().login(
      email: DemoBackend.email,
      password: DemoBackend.password,
    );
  }
  await tester.pumpWidget(const App());
  await tester.pumpAndSettle();
}

/// Shows the app signed in to [server], with Demo mode off.
Future<void> startRealApp(WidgetTester tester, FakeServer server) async {
  addTearDown(resetDI);
  await initDI(
    config: AppConfig(apiBaseUrl: 'https://api.example.com'),
    secureStore: FakeSecureStore(),
    transport: server,
    preferences: preferences(demoMode: false),
  );
  await appContainer.resolve<AuthRepository>().login(
    email: 'user@example.com',
    password: 'secret',
  );
  await tester.pumpWidget(const App());
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  // A long list only builds the rows near the screen.
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      100,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

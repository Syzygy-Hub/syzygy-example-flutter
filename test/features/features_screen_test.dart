import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/app.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/auth/data/auth_session.dart';
import 'package:syzygy_example/features/auth/data/demo_transport.dart';
import 'package:syzygy_example/features/auth/domain/auth_repository.dart';
import 'package:syzygy_example/theme/theme_controller.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../support/fakes.dart';

void main() {
  tearDown(resetDI);

  testWidgets('every demo works from the Features screen', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 2600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await initDI(config: AppConfig(), secureStore: FakeSecureStore());
    await appContainer.resolve<AuthRepository>().login(
      email: DemoTransport.email,
      password: DemoTransport.password,
    );
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Features'));
    await tester.pumpAndSettle();

    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
    }

    await tap('Request with server error');
    expect(find.text('The server had a problem (HTTP 500).'), findsOneWidget);
    await tap('Retry');
    expect(find.text('Hello from the fake server'), findsOneWidget);

    await tap('Expire access token');
    expect(find.text('Access token: expired'), findsOneWidget);
    await tap('Send 5 requests');
    expect(
      find.text('5 of 5 requests succeeded. Token refreshes: 1.'),
      findsOneWidget,
    );

    await tap('Publish event');
    expect(find.text('Received 1. Latest: SampleEvent #1'), findsOneWidget);

    await tap('Increment');
    expect(find.text('Count: 1'), findsOneWidget);

    await tester.tap(find.text('Start stream'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Streaming...'), findsOneWidget);
    await tap('Cancel');
    expect(find.text('Cancelled.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));

    await tap('Dark');
    await tap('Lagoon');
    final context = tester.element(find.text('Theme'));
    expect(SyzygyThemeProvider.of(context), ThemePalette.lagoon.dark);
    await tap('System');
    expect(SyzygyThemeProvider.of(context), ThemePalette.lagoon.light);

    expect(appContainer.resolve<AuthSession>().isSignedIn, isTrue);
    expect(tester.takeException(), isNull);
  });
}

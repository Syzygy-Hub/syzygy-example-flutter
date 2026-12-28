import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/app.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/auth/data/demo_transport.dart';
import 'package:syzygy_example/showcase/services/services_demos.dart';
import 'package:syzygy_example/showcase/services/services_showcase_screen.dart';
import 'package:syzygy_example/showcase/showcase_entry.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('opens from the home screen', (tester) async {
    addTearDown(resetDI);
    await initDI(config: AppConfig(), secureStore: FakeSecureStore());
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, DemoTransport.email);
    await tester.enterText(fields.last, DemoTransport.password);
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Services'), 100);
    await tester.tap(find.text('Services'));
    await tester.pumpAndSettle();
    expect(find.byType(ServicesShowcaseScreen), findsOneWidget);
  });

  testWidgets('every control shows a result', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ServicesShowcaseScreen()));

    final entries = tester
        .widgetList<ShowcaseEntry>(find.byType(ShowcaseEntry))
        .toList();
    expect(entries, hasLength(12));

    for (final entry in entries) {
      final card = find.byWidget(entry);
      final result = find.byKey(ValueKey('result-${entry.title}'));
      for (final action in entry.actions) {
        final button = find.descendant(
          of: card,
          matching: find.widgetWithText(OutlinedButton, action.label),
        );
        await tester.ensureVisible(button);
        await tester.tap(button);
        // The file demo needs real time between its steps.
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)),
          );
          await tester.pump(const Duration(milliseconds: 25));
        }
        final text = tester.widget<Text>(result).data;
        final reason = '${entry.title}: ${action.label}';
        expect(text, isNot('Nothing yet.'), reason: reason);
        expect(text, isNot(startsWith('Unexpected')), reason: reason);
      }
    }
  });

  testWidgets('Pretend offline reaches the detector', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ServicesShowcaseScreen()));
    await tester.pumpAndSettle();
    final toggle = find.byType(Switch);
    await tester.ensureVisible(toggle);
    expect(find.text('Detector: connected'), findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Detector: disconnected'), findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Detector: connected'), findsOneWidget);
  });

  test('demos show what Services does', () async {
    final demos = ServicesDemos();
    addTearDown(demos.dispose);

    expect(await demos.get('items', failures: 2), 'HTTP 200 after 2 retries');
    expect(await demos.get('missing'), 'HTTP 404: not_found');

    await demos.signIn();
    expect(await demos.refresh(), endsWith('stored: sample-2'));
    expect(
      await demos.refresh(reject: true),
      endsWith('Unauthenticated, stored: none'),
    );

    expect(await demos.writeFile('abc'), 'File: abc');
    expect(await demos.deleteFile(), 'No file');

    expect(await demos.fetchConfig(), 'limit: 20');
    demos.changeServer();
    expect(await demos.fetchConfig(), 'limit: 20');
    demos.advanceHour();
    expect(await demos.fetchConfig(), 'limit: 30');

    final logged = await demos.logRequest('');
    for (final secret in ['sam:pw', '123456', 'abc', 'frag', 'Bearer sample']) {
      expect(logged, isNot(contains(secret)));
    }
    expect(logged, contains('q=shoes'));

    expect(await demos.pollNow(), 'Polling detector: connected');
    demos.pretendOffline(true);
    expect(await demos.pollNow(), 'Polling detector: disconnected');
    expect(await demos.checkUrl(), 'URL check: false');
  });
}

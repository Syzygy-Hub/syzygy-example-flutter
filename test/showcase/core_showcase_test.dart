import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/app.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/auth/data/demo_transport.dart';
import 'package:syzygy_example/showcase/core/core_demos.dart';
import 'package:syzygy_example/showcase/core/core_showcase_screen.dart';
import 'package:syzygy_example/showcase/showcase_entry.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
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

    await tester.ensureVisible(find.text('Core'));
    await tester.tap(find.text('Core'));
    await tester.pumpAndSettle();
    expect(find.byType(CoreShowcaseScreen), findsOneWidget);
  });

  testWidgets('every control shows a result', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CoreShowcaseScreen()));

    final entries = tester
        .widgetList<ShowcaseEntry>(find.byType(ShowcaseEntry))
        .toList();
    expect(entries, hasLength(11));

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
        // Long enough for the scheduling demos' timers, one after another.
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
        final text = tester.widget<Text>(result).data;
        final reason = '${entry.title}: ${action.label}';
        expect(text, isNot('Nothing yet.'), reason: reason);
        expect(text, isNot(startsWith('Unexpected')), reason: reason);
      }
    }
  });

  test('demos show what Core does', () {
    final demos = CoreDemos();
    addTearDown(demos.dispose);
    expect(
      demos.showErrors().split('\n').map((line) => line.split(' ').first),
      ['type_mismatch', 'not_registered', 'circular_dependency', 'disposed'],
    );
    expect(demos.push('/members'), startsWith('Blocked'));
    expect(demos.openLink(''), contains('/user {id: 42}'));
    expect(demos.log(LogLevel.info), contains('info at 1000'));
  });
}

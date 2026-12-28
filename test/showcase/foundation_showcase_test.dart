import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/app.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/auth/data/demo_transport.dart';
import 'package:syzygy_example/showcase/foundation/foundation_showcase_screen.dart';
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

    await tester.tap(find.text('Foundation'));
    await tester.pumpAndSettle();
    expect(find.byType(FoundationShowcaseScreen), findsOneWidget);
  });

  testWidgets('every control shows a result', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: FoundationShowcaseScreen()),
    );

    final entries = tester
        .widgetList<ShowcaseEntry>(find.byType(ShowcaseEntry))
        .toList();
    expect(entries, hasLength(21));

    for (final entry in entries) {
      final card = find.byWidget(entry);
      for (final action in entry.actions) {
        final button = find.descendant(
          of: card,
          matching: find.widgetWithText(OutlinedButton, action.label),
        );
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pump();
        final result = tester.widget<Text>(
          find.byKey(ValueKey('result-${entry.title}')),
        );
        final reason = '${entry.title}: ${action.label}';
        expect(result.data, isNot('Nothing yet.'), reason: reason);
        expect(result.data, isNot(startsWith('Unexpected')), reason: reason);
      }
    }
  });
}

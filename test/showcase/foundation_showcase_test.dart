import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/showcase/foundation/foundation_showcase_screen.dart';
import 'package:syzygy_example/showcase/showcase_entry.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('opens from the home screen', (tester) async {
    await startDemoApp(tester, signedIn: true);
    await tapText(tester, 'Showcase');
    await tapText(tester, 'Foundation');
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

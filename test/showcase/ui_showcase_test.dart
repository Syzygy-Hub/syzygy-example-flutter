import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/app.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/auth/data/demo_transport.dart';
import 'package:syzygy_example/showcase/showcase_entry.dart';
import 'package:syzygy_example/showcase/ui/ui_demos.dart';
import 'package:syzygy_example/showcase/ui/ui_showcase_screen.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../support/fakes.dart';

/// Lets real input and output, such as the in-app server, finish.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 25));
  }
}

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.widgetWithText(OutlinedButton, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await _settle(tester);
}

String? _result(WidgetTester tester, String title) =>
    tester.widget<Text>(find.byKey(ValueKey('result-$title'))).data;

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

    await tester.scrollUntilVisible(find.text('UI'), 100);
    await tester.tap(find.text('UI'));
    await _settle(tester);
    expect(find.byType(UiShowcaseScreen), findsOneWidget);
  });

  testWidgets('every control shows a result', (tester) async {
    // A phone-sized screen, so overflows show up.
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: UiShowcaseScreen()));

    final entries = tester
        .widgetList<ShowcaseEntry>(find.byType(ShowcaseEntry))
        .toList();
    expect(entries, hasLength(8));

    for (final entry in entries) {
      for (final action in entry.actions) {
        await _tap(tester, action.label);
        final text = _result(tester, entry.title);
        final reason = '${entry.title}: ${action.label}';
        expect(text, isNot('Nothing yet.'), reason: reason);
        expect(text, isNot(startsWith('Unexpected')), reason: reason);
        expect(tester.takeException(), isNull, reason: reason);
      }
    }
  });

  testWidgets('forms, banner and tracking work on screen', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: UiShowcaseScreen()));

    await _tap(tester, 'Submit');
    expect(_result(tester, 'Forms'), 'Enter a name, Use at least 3 characters');
    expect(find.text('Enter a name'), findsOneWidget);
    await _tap(tester, 'Reset form');
    expect(find.text('Enter a name'), findsNothing);

    final toggle = find.byType(Switch);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await _settle(tester);
    expect(find.text('No internet connection'), findsOneWidget);
    await _tap(tester, 'Unknown');
    expect(find.text('No internet connection'), findsNothing);

    for (final label in ['Named', 'Unnamed']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
    }
    await _tap(tester, 'Show recorded');
    expect(
      _result(tester, 'Button tracking'),
      'Logged 1, tracked 1: {button: showcase_save}',
    );
  });

  testWidgets('images load from the in-app server within the limits', (
    tester,
  ) async {
    // Real requests, to the loopback server only.
    final overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = overrides);
    await tester.pumpWidget(const MaterialApp(home: UiShowcaseScreen()));

    final failed = find.byIcon(Icons.broken_image_outlined);
    await _tap(tester, 'Good');
    expect(failed, findsNothing);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);

    for (final (label, reason) in [
      ('Missing', 'http_status'),
      ('Too large', 'too_large'),
      ('Bad redirect', 'redirect'),
      ('File address', 'unsupported_address'),
    ]) {
      await _tap(tester, label);
      expect(failed, findsOneWidget, reason: label);
      await _tap(tester, 'Show warning');
      expect(
        _result(tester, 'Image loading'),
        contains('reason: $reason'),
        reason: label,
      );
    }
  });

  test('the paged list loads, fails and retries', () async {
    final demos = UiDemos(pageDelay: Duration.zero);
    addTearDown(demos.dispose);

    await demos.loadNext();
    expect(demos.items.value.value!.items, hasLength(20));
    demos.failNextPage();
    await demos.loadNext();
    expect(demos.items.value.error, isNotNull);
    expect(demos.items.value.value!.items, hasLength(20));
    await demos.loadNext();
    expect(demos.items.value.value!.items, hasLength(30));
    expect(demos.items.value.value!.hasNextPage, isFalse);
    expect(demos.resetList(), 'Back to page 1');
  });
}

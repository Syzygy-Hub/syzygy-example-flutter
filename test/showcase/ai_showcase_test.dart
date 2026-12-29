import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_example/app.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/auth/data/demo_transport.dart';
import 'package:syzygy_example/showcase/ai/ai_demos.dart';
import 'package:syzygy_example/showcase/ai/ai_showcase_screen.dart';
import 'package:syzygy_example/showcase/showcase_entry.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../support/fakes.dart';

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.widgetWithText(OutlinedButton, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

String? _result(WidgetTester tester, String title) =>
    tester.widget<Text>(find.byKey(ValueKey('result-$title'))).data;

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.text('Chat'))).brightness;

void main() {
  group('logic', () {
    late AiDemos demos;
    setUp(() => demos = AiDemos(delayMs: 0));
    tearDown(() => demos.dispose());

    test('streams a reply and follows the theme tool call', () async {
      expect(await demos.send(''), 'Reply finished');
      expect(demos.reply.value, contains('demo reply'));
      expect(demos.theme.value, isNull);

      expect(await demos.send('dark mode'), 'Called set_theme(dark)');
      expect(demos.reply.value, 'Switching to dark mode. Done.');
      expect(demos.theme.value, SyzygyTheme.dark);

      await demos.send('light mode');
      expect(demos.theme.value, SyzygyTheme.defaultTheme);
    });

    test('stop ends a reply early', () async {
      final slow = AiDemos(delayMs: 20);
      addTearDown(slow.dispose);
      expect(slow.stop(), 'Nothing to stop');
      final sending = slow.send('hello');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(slow.stop(), 'Stop asked');
      expect(await sending, 'Stopped');
      expect(slow.reply.value, isNot(contains('connected')));
    });

    test('keeps the chosen error', () async {
      expect(
        await demos.fail(AIErrorCode.rateLimited),
        'AI code rate_limited, Foundation code server_error',
      );
      expect(demos.error.value?.message, 'The fake provider was told to fail');
      demos.clearError();
      expect(demos.error.value, isNull);
    });

    test('memory and search', () async {
      await demos.remember('buy milk');
      await demos.remember('call the bank');
      expect(await demos.recall('milk'), 'buy milk');
      expect(await demos.recall(''), 'call the bank\nbuy milk');
      await demos.forget();
      expect(await demos.recall(''), 'No matching note');
      expect(await demos.search('returns days'), startsWith('returns 1.00'));
      expect(await demos.search('zebra'), 'No matching document');
    });

    test('the connectors read their made-up replies', () async {
      expect(
        await demos.openAiStyle(),
        'A made-up OpenAI-style reply.\n'
        'Asked https://demo.invalid/v1/chat/completions',
      );
      expect(
        await demos.claude(),
        'A made-up Claude reply.\nAsked https://demo.invalid/v1/messages',
      );
      expect(
        await demos.custom(),
        'A made-up custom reply.\nAsked https://demo.invalid/ask',
      );
    });
  });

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

    await tester.scrollUntilVisible(find.text('AI'), 100);
    await tester.ensureVisible(find.text('AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI'));
    await tester.pumpAndSettle();
    expect(find.byType(AiShowcaseScreen), findsOneWidget);
  });

  testWidgets('every control shows a result', (tester) async {
    // A phone-sized screen, so overflows show up.
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: AiShowcaseScreen()));

    final entries = tester
        .widgetList<ShowcaseEntry>(find.byType(ShowcaseEntry))
        .toList();
    expect(entries, hasLength(7));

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

  testWidgets('theme and error view change the page', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AiShowcaseScreen()));
    expect(_brightness(tester), Brightness.light);
    await _tap(tester, 'Dark mode');
    expect(_brightness(tester), Brightness.dark);
    // The result survives the theme change.
    expect(_result(tester, 'Chat'), 'Called set_theme(dark)');
    await _tap(tester, 'Light mode');
    expect(_brightness(tester), Brightness.light);

    await _tap(tester, 'Rate limited');
    expect(find.byType(SyzygyErrorView), findsOneWidget);
  });
}

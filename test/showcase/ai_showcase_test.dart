import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_example/showcase/ai/agent_demo.dart';
import 'package:syzygy_example/showcase/ai/ai_demos.dart';
import 'package:syzygy_example/showcase/ai/ai_showcase_screen.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../support/app_harness.dart';
import '../support/showcase_harness.dart';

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
      await demos.retry();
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
    await startDemoApp(tester, signedIn: true);
    await tapText(tester, 'Showcase');
    await tapText(tester, 'AI');
    expect(find.byType(AiShowcaseScreen), findsOneWidget);
  });

  testWidgets('every entry opens and every button gives a result', (
    tester,
  ) async {
    await pumpShowcase(tester, const AiShowcaseScreen());
    await expectEveryEntryWorks(tester, const [
      'Chat',
      'Errors',
      'Memory',
      'Search',
      'OpenAI-style connector',
      'Claude connector',
      'Custom connector',
      'Agent',
    ]);
  });

  testWidgets('every entry fits a small phone with large text', (tester) async {
    await expectEveryEntryFits(tester, const AiShowcaseScreen());
  });

  testWidgets('a tool call themes the panel only, and errors can be retried', (
    tester,
  ) async {
    await pumpShowcase(tester, const AiShowcaseScreen());
    Finder button(String label) => find.widgetWithText(SecondaryButton, label);
    Color? replyColor() =>
        tester.widget<Text>(find.textContaining('Reply:')).style?.color;

    expect(
      await tapIn(tester, 'Chat', button('Dark mode')),
      'Called set_theme(dark)',
    );
    expect(replyColor(), SyzygyTheme.dark.colors.textPrimary);
    expect(
      Theme.of(tester.element(find.text('Chat'))).brightness,
      Brightness.light,
    );
    await tapIn(tester, 'Chat', button('Light mode'));
    expect(replyColor(), SyzygyTheme.defaultTheme.colors.textPrimary);

    for (final label in ['Rate limited', 'No network', 'Timeout']) {
      await tapIn(tester, 'Errors', button(label));
      expect(
        await tapIn(tester, 'Errors', find.text('Retry')),
        startsWith('Answered:'),
      );
      expect(find.byType(SyzygyErrorView), findsNothing);
    }
    await tapIn(tester, 'Errors', button('Bad key'));
    expect(find.text('Retry'), findsNothing);
  });

  test('the agent asks before it runs a tool', () async {
    expect(
      await runAgent(approve: true),
      'set_theme: ok. The theme would be dark.\n'
      'Answer: Done.\nStopped because: completed',
    );
    expect(await runAgent(approve: false), contains('not approved'));
  });

  test('request options and parts reach the body', () async {
    final demos = AiDemos(delayMs: 0);
    addTearDown(demos.dispose);
    expect(
      await demos.requestOptions(),
      allOf(contains('tool_choice: required'), contains('json_schema')),
    );
    final parts = await demos.contentParts();
    expect(parts, startsWith('Sent: text, image_url, file'));
    expect(parts, isNot(contains('Hm.')));
  });
}

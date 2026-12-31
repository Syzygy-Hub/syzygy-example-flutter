import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/assistant/data/assistant_configuration.dart';
import 'package:syzygy_example/features/assistant/domain/ai_settings.dart';
import 'package:syzygy_example/features/assistant/presentation/assistant_chat.dart';
import 'package:syzygy_example/features/assistant/presentation/assistant_screen.dart';
import 'package:syzygy_example/theme/appearance_controller.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../support/app_harness.dart';
import '../support/fake_ai.dart';
import '../support/fakes.dart';

const _key = 'made-up-key-123';

class _LockableStore extends FakeSecureStore {
  bool locked = false;

  @override
  Future<void> write(String key, String value) async {
    if (locked) throw StateError('locked');
    await super.write(key, value);
  }

  @override
  Future<void> delete(String key) async {
    if (locked) throw StateError('locked');
    await super.delete(key);
  }
}

/// Refuses every write.
class _FullSettings extends MockStorageProvider {
  @override
  Future<void> set<T>(T value, StorageKey<T> key) async =>
      throw StateError('full');
}

Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (w) =>
        (w is TextInput && w.label == label) ||
        (w is SecureInput && w.label == label),
  ),
  matching: find.byType(TextFormField),
);

EditableText _editable(WidgetTester tester, String label) =>
    tester.widget<EditableText>(
      find.descendant(of: _field(label), matching: find.byType(EditableText)),
    );

Future<void> _choose(WidgetTester tester, String provider) async {
  final dropdown = find.byType(DropdownButton<AssistantProvider>);
  await tester.ensureVisible(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(provider).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('chat in Demo mode changes the app theme', (tester) async {
    await startDemoApp(tester, signedIn: true);
    await tapText(tester, 'Assistant');
    expect(find.text('Using: Demo assistant'), findsOneWidget);
    expect(find.text('Ask something, or try "dark mode".'), findsOneWidget);

    await tester.enterText(_field('Message'), 'dark mode');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(find.text('Stop'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('dark mode'), findsOneWidget);
    expect(find.text('Done.'), findsOneWidget);
    expect(appContainer.resolve<AppearanceController>().mode, ThemeMode.dark);
    expect(
      SyzygyThemeProvider.of(tester.element(find.text('Done.'))),
      SyzygyTheme.dark,
    );

    await tapText(tester, 'Clear chat');
    expect(find.text('Done.'), findsNothing);
  });

  testWidgets('leaving the screen stops the reply', (tester) async {
    await startDemoApp(tester, signedIn: true);
    await tapText(tester, 'Assistant');
    await tester.enterText(_field('Message'), 'hello');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 40));
    final chat = appContainer.resolve<AssistantChat>();
    expect(chat.isReplying, isTrue);

    await tester.tap(find.byType(AppBackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(chat.isReplying, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed reply shows the error view, and Retry works', (
    tester,
  ) async {
    final ai = FakeAiTransport()..status = 503;
    await startDemoApp(tester, settings: preferences(demoMode: false), ai: ai);
    await appContainer.resolve<AssistantConfiguration>().save(
      const AiSettings().choosing(AssistantProvider.custom, (
        address: 'https://ai.test/ask',
        model: 'm',
      )),
      key: _key,
    );
    await tester.pumpWidget(const MaterialApp(home: AssistantScreen()));
    expect(find.text('Using: Custom, m'), findsOneWidget);
    await tester.enterText(_field('Message'), 'hello');
    await tester.pump();
    await tapText(tester, 'Send');
    expect(find.byType(SyzygyErrorView), findsOneWidget);

    ai
      ..status = 200
      ..body = 'data: {"text":"Back"}\n\ndata: [DONE]\n\n';
    await tapText(tester, 'Retry');
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(find.byType(SyzygyErrorView), findsNothing);
  });

  testWidgets('AI Settings: checks, saves, hides and removes the key', (
    tester,
  ) async {
    final store = _LockableStore();
    final settings = preferences(demoMode: false);
    await startDemoApp(tester, secureStore: store, settings: settings);
    await tapText(tester, 'Settings');
    await tapText(tester, 'AI Settings');
    expect(find.text('Using: Demo assistant'), findsOneWidget);
    expect(find.textContaining('Demo mode is on'), findsNothing);
    expect(
      find.text(
        'A key stored on a device can be extracted. A production app should '
        'call its own server.',
      ),
      findsOneWidget,
    );

    await _choose(tester, 'Claude');
    expect(find.text('claude-opus-5-6'), findsOneWidget);
    await _choose(tester, 'OpenAI-style');
    expect(find.text('https://api.openai.com/v1'), findsOneWidget);
    await tester.enterText(_field('Base URL'), 'http://ai.test');
    await tapText(tester, 'Save');
    expect(find.text('Enter a model.'), findsOneWidget);
    expect(find.text('Enter a valid https address.'), findsOneWidget);
    expect(settings.storage['ai_settings'], isNull);

    await tester.enterText(_field('Base URL'), 'https://ai.test/v1');
    await tester.enterText(_field('Model'), 'm1');
    await tester.enterText(_field('API key'), _key);
    expect(_editable(tester, 'API key').obscureText, isTrue);
    expect(find.byTooltip('Show key'), findsOneWidget);

    store.locked = true;
    await tapText(tester, 'Save');
    expect(
      find.text('The key could not be saved, so nothing was saved.'),
      findsOneWidget,
    );
    expect(settings.storage['ai_settings'], isNull);

    store.locked = false;
    await tapText(tester, 'Save');
    expect(find.text('Saved'), findsOneWidget);
    // The keyboard is closed, so nothing covers the message.
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('Using: OpenAI-style, m1'), findsOneWidget);
    expect(find.text('Key saved'), findsOneWidget);
    expect(find.text('••••••••'), findsOneWidget);
    // The field is empty again, so showing it reveals nothing of the key.
    await tester.ensureVisible(find.byTooltip('Show key'));
    await tester.tap(find.byTooltip('Show key'));
    await tester.pumpAndSettle();
    expect(_editable(tester, 'API key').controller.text, isEmpty);
    expect(find.textContaining(_key.substring(0, 6)), findsNothing);

    store.locked = true;
    await tapText(tester, 'Remove key');
    expect(find.text('The key could not be removed.'), findsOneWidget);
    store.locked = false;
    await tapText(tester, 'Remove key');
    expect(find.text('Key saved'), findsNothing);
    expect(find.text('Using: Demo assistant'), findsOneWidget);
    expect('${store.values}', isNot(contains(_key)));
  });

  testWidgets('a key that saves without its settings is said', (tester) async {
    final store = FakeSecureStore();
    await startDemoApp(tester, secureStore: store, settings: _FullSettings());
    await tapText(tester, 'Settings');
    await tapText(tester, 'AI Settings');
    await _choose(tester, 'Claude');
    await tester.enterText(_field('API key'), _key);
    await tapText(tester, 'Save');

    expect(
      find.text('The settings could not be saved. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Saved'), findsNothing);
    // The key is there, so it can be seen and removed.
    expect(find.text('Key saved'), findsOneWidget);
    await tapText(tester, 'Remove key');
    expect('${store.values}', isNot(contains(_key)));
  });

  testWidgets('a typed key does not follow to another provider', (
    tester,
  ) async {
    await startDemoApp(tester);
    await tapText(tester, 'Settings');
    await tapText(tester, 'AI Settings');
    expect(
      find.text('Demo mode is on, so the demo assistant is used.'),
      findsOneWidget,
    );
    await _choose(tester, 'Custom');
    await tester.enterText(_field('Model'), 'mine');
    await tester.enterText(_field('API key'), _key);
    await _choose(tester, 'Claude');
    expect(_editable(tester, 'API key').controller.text, isEmpty);
    await _choose(tester, 'Custom');
    expect(find.text('mine'), findsOneWidget);
  });

  testWidgets('both screens fit a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await startDemoApp(tester, signedIn: true);

    await tapText(tester, 'Assistant');
    await tester.enterText(_field('Message'), 'light mode');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Done.'), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();

    await tapText(tester, 'Settings');
    await tapText(tester, 'AI Settings');
    await _choose(tester, 'OpenAI-style');
    expect(tester.takeException(), isNull);
  });
}

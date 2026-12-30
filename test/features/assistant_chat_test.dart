import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_example/features/assistant/data/ai_settings_store.dart';
import 'package:syzygy_example/features/assistant/data/assistant_configuration.dart';
import 'package:syzygy_example/features/assistant/presentation/assistant_chat.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';

import '../support/fake_ai.dart';

void main() {
  late List<ThemeMode> themes;

  AssistantChat chatWith(LLMProvider provider) {
    themes = [];
    final chat = AssistantChat(
      AssistantConfiguration(
        isDemoMode: true,
        store: AiSettingsStore(
          settings: MockStorageProvider(),
          keys: MockStorageProvider(),
        ),
        demoProvider: provider,
      ),
      themes.add,
    );
    addTearDown(chat.dispose);
    return chat;
  }

  List<String> texts(AssistantChat chat) => [
    for (final m in chat.messages) '${m.isFromUser ? '>' : '<'} ${m.text}',
  ];

  test('"dark mode" runs the theme tool and shows the closing words', () async {
    final chat = chatWith(const FakeLLMProvider(delayMs: 0));
    await chat.send('  Dark mode please ');

    expect(themes, [ThemeMode.dark]);
    expect(texts(chat), [
      '> Dark mode please',
      '< Switching to dark mode.',
      '< Done.',
    ]);
    expect(chat.isReplying, isFalse);
    expect(chat.error, isNull);
  });

  test('every theme works, and its result goes back', () async {
    for (final mode in ThemeMode.values) {
      final provider = ScriptedProvider([
        () => toolReply('set_theme', {'theme': mode.name}, id: 'c1'),
        () => textReply('ok'),
      ]);
      await chatWith(provider).send('go');

      expect(themes, [mode]);
      final result = provider.requests.last.messages.last.toolCallResult!;
      expect(result.toolCallId, 'c1');
      expect(result.isError, isFalse);
    }
  });

  test('an unknown tool or a bad argument is an error result', () async {
    for (final (name, arguments) in [
      ('delete_all', {'theme': 'dark'}),
      ('set_theme', {'theme': 'pink'}),
      ('set_theme', {'theme': 1}),
      ('set_theme', <String, Object?>{}),
    ]) {
      final provider = ScriptedProvider([
        () => toolReply(name, arguments),
        () => textReply('sorry'),
      ]);
      final chat = chatWith(provider);
      await chat.send('go');

      expect(themes, isEmpty);
      final result = provider.requests.last.messages.last.toolCallResult!;
      expect(result.isError, isTrue, reason: '$name $arguments');
      expect(texts(chat), ['> go', '< sorry']);
    }
  });

  test('at most 5 tool rounds for one message', () async {
    final provider = ScriptedProvider([
      () => toolReply('set_theme', {'theme': 'dark'}),
    ]);
    final chat = chatWith(provider);
    await chat.send('loop');

    expect(themes, hasLength(5));
    expect(provider.requests, hasLength(6));
    expect(
      chat.error?.message,
      'The assistant used too many tools for one message.',
    );
    expect(chat.error?.isRetryable, isFalse);
    expect(chat.isReplying, isFalse);
  });

  test('stop keeps what arrived, and the chat goes on', () async {
    final chat = chatWith(const FakeLLMProvider(delayMs: 5));
    final arrived = Completer<void>();
    chat.addListener(() {
      if (chat.messages.length == 2 && !arrived.isCompleted) arrived.complete();
    });
    final sending = chat.send('hello');
    await arrived.future;
    expect(chat.isReplying, isTrue);
    chat.stop();
    await sending;
    final partial = chat.messages.last.text;
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(chat.isReplying, isFalse);
    expect(chat.error, isNull);
    expect(chat.messages.last.text, partial);
    expect(partial, isNot(contains('connected')));

    await chat.send('again');
    expect(chat.messages.last.text, contains('connected'));
  });

  test('stopping before a tool call leaves the theme alone', () async {
    final chat = chatWith(const FakeLLMProvider(delayMs: 5));
    chat.addListener(() {
      if (chat.messages.length == 2) chat.stop();
    });
    await chat.send('dark mode');
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(themes, isEmpty);
  });

  test('retry sends the same message without repeating it', () async {
    final provider = ScriptedProvider([
      () => textReply('first'),
      () => throw const AIError(AIErrorCode.timeout, 'Too slow'),
      () => textReply('second'),
    ]);
    final chat = chatWith(provider);
    await chat.send('one');
    await chat.send('two');
    expect(chat.error?.message, 'Too slow');
    expect(chat.error?.isRetryable, isTrue);

    await chat.retry();
    expect(chat.error, isNull);
    expect(texts(chat), ['> one', '< first', '> two', '< second']);
    expect(provider.requests.last.messages.map((m) => m.text), [
      'one',
      'first',
      'two',
    ]);
  });

  test('an empty first reply is an error, an empty last one is not', () async {
    List<LLMStreamEvent> empty() => const [StreamDone(LLMResponse())];
    final chat = chatWith(ScriptedProvider([empty]));
    await chat.send('hi');
    expect(chat.error?.message, 'The assistant sent an empty reply.');

    final afterTool = chatWith(
      ScriptedProvider([
        () => toolReply('set_theme', {'theme': 'light'}),
        empty,
      ]),
    );
    await afterTool.send('hi');
    expect(afterTool.error, isNull);
  });

  test('a failure that is not an AIError says so in plain words', () async {
    final chat = chatWith(ScriptedProvider([() => throw StateError('odd')]));
    await chat.send('hi');
    expect(chat.error?.message, 'The assistant could not reply.');
  });

  test('clear forgets everything, also during a reply', () async {
    final chat = chatWith(const FakeLLMProvider(delayMs: 5));
    final arrived = Completer<void>();
    chat.addListener(() {
      if (chat.messages.length == 2 && !arrived.isCompleted) arrived.complete();
    });
    final sending = chat.send('hello');
    await arrived.future;
    chat.clear();
    await sending;
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(chat.messages, isEmpty);
    expect(chat.isReplying, isFalse);
  });

  test('blank text is not sent', () async {
    final chat = chatWith(const FakeLLMProvider(delayMs: 0));
    await chat.send('  ');
    expect(chat.messages, isEmpty);
  });
}

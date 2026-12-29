import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/demo/demo_backend.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/assistant/data/ai_settings_store.dart';
import 'package:syzygy_example/features/assistant/data/assistant_configuration.dart';
import 'package:syzygy_example/features/assistant/domain/ai_settings.dart';
import 'package:syzygy_example/features/assistant/presentation/assistant_chat.dart';
import 'package:syzygy_example/features/auth/domain/auth_repository.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';

import '../support/app_harness.dart';
import '../support/fake_ai.dart';
import '../support/fake_server.dart';
import '../support/fakes.dart';

const _key = 'made-up-key-123';

const _values = <AssistantProvider, ProviderValues>{
  AssistantProvider.demo: (address: '', model: ''),
  AssistantProvider.openAI: (address: 'https://ai.test/v1', model: 'm1'),
  AssistantProvider.claude: (address: '', model: 'm2'),
  AssistantProvider.custom: (address: 'https://ai.test/ask', model: 'm3'),
};

AiSettings _settings(AssistantProvider provider) =>
    const AiSettings().choosing(provider, _values[provider]!);

void main() {
  late FakeAiTransport transport;
  late MockStorageProvider settings;
  late FakeSecureStore store;

  setUp(() {
    transport = FakeAiTransport();
    settings = preferences();
    store = FakeSecureStore();
  });

  group('provider choice', () {
    for (final demoMode in [true, false]) {
      for (final provider in AssistantProvider.values) {
        for (final withKey in [true, false]) {
          test('Demo mode $demoMode, ${provider.name}, key $withKey', () async {
            final configuration = AssistantConfiguration(
              isDemoMode: demoMode,
              store: AiSettingsStore(
                settings: settings,
                keys: MockStorageProvider(),
              ),
              demoProvider: const FakeLLMProvider(delayMs: 0),
              transport: transport,
            );
            addTearDown(configuration.dispose);
            await configuration.save(
              _settings(provider),
              key: withKey ? _key : null,
            );
            final real =
                !demoMode && withKey && provider != AssistantProvider.demo;

            expect(
              configuration.label,
              real
                  ? 'Using: ${provider.title}, ${_values[provider]!.model}'
                  : 'Using: Demo assistant',
            );
            expect(configuration.makeProvider(), switch (provider) {
              _ when !real => isA<FakeLLMProvider>(),
              AssistantProvider.openAI => isA<OpenAICompatibleProvider>(),
              AssistantProvider.claude => isA<ClaudeProvider>(),
              _ => isA<CustomLLMProvider>(),
            });
          });
        }
      }
    }
  });

  group('in the app', () {
    tearDown(resetDI);

    Future<void> start({bool demoMode = false}) {
      if (settings.storage['demo_mode'] == null) {
        settings.setEncoded('demo_mode', '$demoMode');
      }
      return initDI(
        config: AppConfig(apiBaseUrl: 'https://api.example.com'),
        secureStore: store,
        transport: FakeServer(),
        preferences: settings,
        demoDelay: Duration.zero,
        aiTransport: transport,
      );
    }

    AssistantConfiguration configuration() =>
        appContainer.resolve<AssistantConfiguration>();
    AssistantChat chat() => appContainer.resolve<AssistantChat>();
    AuthRepository auth() => appContainer.resolve<AuthRepository>();

    test('OpenAI-style: address, key, model and the tool', () async {
      await start();
      await configuration().save(
        _settings(AssistantProvider.openAI),
        key: _key,
      );
      transport.body =
          'data: {"choices":[{"delta":{"content":"Hi"}}]}\n\n'
          'data: {"choices":[{"delta":{},"finish_reason":"stop"}]}\n\n'
          'data: [DONE]\n\n';
      await chat().send('hello');

      expect(chat().messages.last.text, 'Hi');
      final request = transport.requests.single;
      expect('${request.url}', 'https://ai.test/v1/chat/completions');
      expect(request.headers['authorization'], 'Bearer $_key');
      expect(transport.lastBody['model'], 'm1');
      expect('${transport.lastBody['tools']}', contains('set_theme'));
    });

    test('Claude: address, key, model and the tool', () async {
      await start();
      await configuration().save(
        _settings(AssistantProvider.claude),
        key: _key,
      );
      transport.body = [
        {
          'type': 'message_start',
          'message': {
            'id': 'x',
            'model': 'm2',
            'usage': {'input_tokens': 1, 'output_tokens': 1},
          },
        },
        {
          'type': 'content_block_start',
          'index': 0,
          'content_block': {'type': 'text', 'text': ''},
        },
        {
          'type': 'content_block_delta',
          'index': 0,
          'delta': {'type': 'text_delta', 'text': 'Hi'},
        },
        {'type': 'content_block_stop', 'index': 0},
        {
          'type': 'message_delta',
          'delta': {'stop_reason': 'end_turn'},
          'usage': {'output_tokens': 1},
        },
        {'type': 'message_stop'},
      ].map((e) => 'event: ${e['type']}\ndata: ${jsonEncode(e)}\n\n').join();
      await chat().send('hello');

      expect(chat().error, isNull);
      expect(chat().messages.last.text, 'Hi');
      final request = transport.requests.single;
      expect('${request.url}', 'https://api.anthropic.com/v1/messages');
      expect(request.headers['x-api-key'], _key);
      expect(transport.lastBody['model'], 'm2');
      expect('${transport.lastBody['tools']}', contains('set_theme'));
    });

    test('Custom: the documented request and reply, and no tools', () async {
      await start();
      await configuration().save(
        _settings(AssistantProvider.custom),
        key: _key,
      );
      transport.body =
          'data: {"text":"Hi "}\n\ndata: {"text":"there"}\n\ndata: [DONE]\n\n';
      await chat().send('hello');

      expect(chat().messages.last.text, 'Hi there');
      final request = transport.requests.single;
      expect('${request.url}', 'https://ai.test/ask');
      expect(request.headers['authorization'], 'Bearer $_key');
      expect(transport.lastBody, {
        'model': 'm3',
        'messages': [
          {'role': 'user', 'content': 'hello'},
        ],
        'stream': true,
      });

      transport.body = '{"text":"Whole"}';
      final whole = await configuration().makeProvider().complete(
        LLMRequest(
          model: 'm3',
          messages: [LLMMessage.fromText(MessageRole.user, 'hello')],
        ),
      );
      expect(whole.content, 'Whole');
    });

    test('in Demo mode no AI request leaves the app', () async {
      await start(demoMode: true);
      await configuration().save(
        _settings(AssistantProvider.openAI),
        key: _key,
      );
      await chat().send('hello');

      expect(chat().messages.last.text, contains('demo reply'));
      expect(transport.requests, isEmpty);
    });

    test('the key is in secure storage only, not in logs or errors', () async {
      await start();
      final logged = <String>[];
      await runZoned(
        () async {
          await configuration().save(
            _settings(AssistantProvider.openAI),
            key: _key,
          );
          await auth().login(email: 'user@example.com', password: 'secret');
          transport
            ..status = 401
            ..body = '{"error":{"message":"Bad key $_key"}}';
          await chat().send('hello');
        },
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, line) => logged.add(line),
        ),
      );

      expect(
        store.values.entries.where((e) => e.value.contains(_key)).single.key,
        'ai.api_key.openAI',
      );
      expect('${settings.storage}', isNot(contains(_key)));
      final error = chat().error!;
      expect(error.message, contains('Bad key'));
      expect('$error ${error.message}', isNot(contains(_key)));
      expect(logged, isNotEmpty);
      expect(logged.join('\n'), isNot(contains(_key)));
    });

    test(
      'settings and keys outlive a restart, sign-out and Demo mode',
      () async {
        await start();
        await configuration().save(
          _settings(AssistantProvider.claude),
          key: _key,
        );
        await auth().login(email: 'user@example.com', password: 'secret');
        await auth().logout();
        await switchDemoMode(on: true);
        expect(configuration().label, 'Using: Demo assistant');
        expect(configuration().hasKey(AssistantProvider.claude), isTrue);
        await switchDemoMode(on: false);
        await resetDI();
        await start();

        expect(configuration().label, 'Using: Claude, m2');
        // Each provider keeps its own values.
        expect(
          configuration().settings.valuesOf(AssistantProvider.openAI).address,
          'https://api.openai.com/v1',
        );
      },
    );

    test('what clears the messages, and what does not', () async {
      await start(demoMode: true);
      Future<void> talk() async {
        await chat().send('hello');
        expect(chat().messages, isNotEmpty);
      }

      await auth().login(
        email: DemoBackend.email,
        password: DemoBackend.password,
      );
      await pumpEventQueue();
      await talk();
      await auth().logout();
      await pumpEventQueue();
      expect(chat().messages, isEmpty);

      await talk();
      await switchDemoMode(on: false);
      expect(chat().messages, isEmpty);

      transport.body = 'data: {"text":"Hi"}\n\ndata: [DONE]\n\n';
      final custom = _settings(AssistantProvider.custom);
      Future<void> save(ProviderValues values, {String? key}) => configuration()
          .save(custom.choosing(AssistantProvider.custom, values), key: key);
      await talk();
      await save((address: 'https://ai.test/ask', model: 'a'));
      expect(chat().messages, isNotEmpty, reason: 'still the demo assistant');
      await save((address: 'https://ai.test/ask', model: 'a'), key: _key);
      expect(chat().messages, isEmpty, reason: 'another provider');

      await talk();
      await save((address: 'https://ai.test/ask', model: 'b'));
      expect(chat().messages, isNotEmpty, reason: 'only another model');
      await save((address: 'https://other.test/ask', model: 'b'));
      expect(chat().messages, isEmpty, reason: 'another address');

      await talk();
      await configuration().removeKey(AssistantProvider.custom);
      expect(chat().messages, isEmpty, reason: 'back to the demo assistant');
    });

    test('unreadable settings fall back to the first values', () async {
      settings.setEncoded('ai_settings', '{"provider":"other"}');
      await start();
      expect(configuration().settings.provider, AssistantProvider.demo);
    });
  });

  test('an address is https, or http to this device', () {
    for (final good in [
      'https://api.example.com/v1',
      'http://localhost:8080/v1',
      'http://127.0.0.1',
      'http://[::1]:1234',
    ]) {
      expect(AiSettings.isValidAddress(good), isTrue, reason: good);
    }
    for (final bad in [
      '',
      'api.example.com',
      'http://api.example.com',
      'http://localhost.example.com',
      'https://',
      'https://exa mple.com',
      'https://example.com/a b',
      'ftp://example.com',
      'https://user:pw@example.com',
    ]) {
      expect(AiSettings.isValidAddress(bad), isFalse, reason: bad);
    }
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import 'demo_reply_transport.dart';

/// The logic behind the AI showcase. Nothing leaves the device and no key is
/// used.
class AiDemos {
  AiDemos({this.delayMs = 120});

  /// The pause before each piece of a fake reply.
  final int delayMs;

  /// The reply as it arrives.
  final reply = ValueNotifier<String>('');

  /// The theme picked by the last `set_theme` call, or null before one.
  final theme = ValueNotifier<SyzygyTheme?>(null);

  /// The error being shown, or null.
  final error = ValueNotifier<SyzygyError?>(null);

  AICancellationToken? _running;
  final NamespacedMemoryManager _memory = InMemoryMemoryManager();
  var _notes = 0;

  final _documents = InMemoryRAGProvider()
    ..add('returns', 'Returns are accepted within thirty days.')
    ..add('delivery', 'Delivery takes three to five days.')
    ..add('support', 'Support answers within one day.');

  void dispose() {
    _running?.cancel();
    reply.dispose();
    theme.dispose();
    error.dispose();
  }

  // Chat

  /// Streams a fake reply into [reply]. A `set_theme` call changes [theme] and
  /// its result is sent back for the closing words.
  Future<String> send(String input) async {
    _running?.cancel();
    final token = _running = AICancellationToken();
    final provider = FakeLLMProvider(delayMs: delayMs);
    final messages = [
      LLMMessage.fromText(
        MessageRole.user,
        input.trim().isEmpty ? 'hello' : input,
      ),
    ];
    var shown = '';
    final used = <String>[];
    void show(String text) {
      // A newer message owns the text.
      if (identical(_running, token)) reply.value = text;
    }

    show('');
    try {
      while (true) {
        LLMResponse? response;
        await for (final event in provider.stream(
          LLMRequest(
            model: 'fake',
            messages: messages,
            cancellationToken: token,
          ),
        )) {
          if (event is TextDelta) show(shown += event.text);
          if (event is StreamDone) response = event.response;
        }
        final calls = response?.toolCalls ?? const [];
        if (calls.isEmpty) break;
        messages.add(
          LLMMessage(
            role: MessageRole.assistant,
            parts: response!.parts,
            toolCalls: calls,
          ),
        );
        for (final call in calls) {
          final name = call.arguments['theme']?.stringValue;
          if (call.name != 'set_theme' || name == null) continue;
          theme.value = name == 'dark'
              ? SyzygyTheme.dark
              : SyzygyTheme.defaultTheme;
          used.add('set_theme($name)');
          messages.add(
            LLMMessage.toolResult(
              ToolCallResult(toolCallId: call.id, content: 'Theme set'),
            ),
          );
        }
        if (messages.last.role != MessageRole.tool) break;
        show(shown += ' ');
      }
    } on AIError catch (e) {
      if (e.code != AIErrorCode.cancelled) rethrow;
      return 'Stopped';
    }
    return used.isEmpty ? 'Reply finished' : 'Called ${used.join(', ')}';
  }

  /// Every event of one fake reply, in order.
  Future<String> events() async {
    final request = LLMRequest(
      model: 'fake',
      messages: [LLMMessage.fromText(MessageRole.user, 'dark mode')],
    );
    final provider = const FakeLLMProvider(delayMs: 0);
    return [
      await for (final event in provider.stream(request))
        switch (event) {
          TextDelta(:final text) => 'text: $text',
          ThinkingDelta(:final text) => 'thinking: $text',
          ToolCallStart(:final name) => 'tool call starts: $name',
          ToolCallDelta(:final argumentsDelta) => 'arguments: $argumentsDelta',
          ToolCallEnd(:final toolCall) => 'tool call ends: ${toolCall.id}',
          UsageEvent(:final tokenUsage) => _tokens(tokenUsage),
          StreamDone(:final response) => _finished(response.finishReason),
        },
    ].join('\n');
  }

  static String _tokens(TokenUsage usage) =>
      'usage: ${usage.promptTokens} + ${usage.completionTokens} tokens';

  static String _finished(FinishReason? reason) => 'done: ${reason?.name}';

  String stop() {
    final running = _running;
    if (running == null || running.isCancelled) return 'Nothing to stop';
    running.cancel();
    return 'Stop asked';
  }

  // Errors

  /// Makes the fake fail with [code] and keeps the error for the error view.
  Future<String> fail(String code) async {
    try {
      await FakeLLMProvider(delayMs: 0, failWith: code).complete(_hello);
      return 'No error';
    } on AIError catch (e) {
      final shown = AISyzygyError(e);
      error.value = shown;
      return 'AI code ${e.code}, Foundation code ${shown.code}';
    }
  }

  /// The same call again. This time the provider answers.
  Future<String> retry() async {
    final response = await const FakeLLMProvider(delayMs: 0).complete(_hello);
    error.value = null;
    return 'Answered: ${response.content}';
  }

  // Memory and search

  Future<String> remember(String input) async {
    if (input.trim().isEmpty) return 'Type a note first';
    final turn = ConversationTurn(
      role: TurnRole.user,
      content: input.trim(),
      timestamp: SyzygyTimestamp.now(),
    );
    await _memory.add(
      MemoryEntry(
        id: 'note-${++_notes}',
        content: turn.content,
        timestamp: turn.timestamp,
        type: turn.role.name,
      ),
    );
    return 'Remembered. Notes: $_notes';
  }

  /// Notes sharing a word with [query]; all of them, newest first, without one.
  Future<String> recall(String query) async {
    final MemoryManager memory = _memory;
    final found = await memory.retrieve(query, 5);
    return found.isEmpty
        ? 'No matching note'
        : found.map((e) => e.content).join('\n');
  }

  /// A namespace keeps its notes apart from the others.
  Future<String> useNamespace() async {
    await _memory.addToNamespace(
      MemoryEntry(
        id: 'work',
        content: 'a note for work',
        timestamp: SyzygyTimestamp.now(),
        type: 'note',
      ),
      'work',
    );
    final work = await _memory.retrieveFromNamespace('', 'work');
    final common = await _memory.retrieve('', 100);
    return 'Notes in work: ${work.length}, in default: ${common.length}';
  }

  Future<String> forget() async {
    await _memory.clear();
    _notes = 0;
    return 'Forgotten';
  }

  Future<String> search(String query) async {
    final RAGProvider documents = _documents;
    final List<RAGChunk> chunks = await documents.retrieve(
      query.trim().isEmpty ? 'delivery days' : query,
      options: RAGOptions(maxResults: 2, scoreThreshold: 0.3),
    );
    return chunks.isEmpty
        ? 'No matching document'
        : chunks
              .map((c) => '${c.id} ${c.score.toStringAsFixed(2)}: ${c.content}')
              .join('\n');
  }

  Future<String> embed(String input) async {
    final EmbeddingProvider provider = _VowelEmbeddings();
    final Embedding embedding = await provider.embed(
      input.trim().isEmpty ? 'delivery days' : input,
    );
    return '${embedding.dimensions} numbers: ${embedding.values.join(', ')}';
  }

  // Connectors, each against a made-up reply inside the app

  Future<String> openAiStyle() {
    final transport = _openAiReply();
    const ApiKeySupplier key = _noKey;
    return _ask(
      OpenAICompatibleProvider(
        baseUrl: 'https://demo.invalid/v1',
        apiKey: key,
        transport: transport,
      ),
      transport,
    );
  }

  /// A real app reads the key from secure storage here, for every request.
  static Future<String?> _noKey() async => null;

  /// What the request options become in the body that is sent.
  Future<String> requestOptions() async {
    const choices = <ToolChoice>[
      ToolChoiceAuto(),
      ToolChoiceNone(),
      ToolChoiceRequired(),
      ToolChoiceTool('set_theme'),
    ];
    const formats = <ResponseFormat>[
      ResponseFormatText(),
      ResponseFormatJsonObject(),
      ResponseFormatJsonSchema(name: 'answer', schema: {}),
    ];
    const tool = ToolDefinition(
      name: 'set_theme',
      description: 'Pretends to set a theme',
      inputSchema: {},
    );
    return [
      for (final choice in choices)
        'tool_choice: ${(await _sent(LLMRequest(model: 'demo', messages: _hello.messages, tools: const [tool], toolChoice: choice)))['tool_choice']}',
      for (final format in formats)
        'response_format: ${(await _sent(LLMRequest(model: 'demo', messages: _hello.messages, responseFormat: format)))['response_format']}',
    ].join('\n');
  }

  /// A message can hold more than text. Thinking is never sent back.
  Future<String> contentParts() async {
    const parts = <ContentPart>[
      TextPart('Look at these'),
      ImagePart.url('https://demo.invalid/a.png'),
      FilePart('aGVsbG8=', mimeType: 'text/plain', filename: 'a.txt'),
    ];
    final body = await _sent(
      const LLMRequest(
        model: 'demo',
        messages: [
          LLMMessage(role: MessageRole.user, parts: parts),
          LLMMessage(
            role: MessageRole.assistant,
            parts: [ThinkingPart('Hm.'), TextPart('A text file')],
          ),
        ],
      ),
    );
    final [question, answer] = body['messages'] as List;
    return 'Sent: ${[for (final part in question['content']) part['type']].join(', ')}\n'
        'Sent back: ${answer['content']}';
  }

  static Future<Map<String, dynamic>> _sent(LLMRequest request) async {
    final transport = _openAiReply();
    await OpenAICompatibleProvider(
      baseUrl: 'https://demo.invalid/v1',
      transport: transport,
    ).complete(request);
    return transport.body;
  }

  static DemoReplyTransport _openAiReply() => DemoReplyTransport({
    'choices': [
      {
        'message': {'content': 'A made-up OpenAI-style reply.'},
        'finish_reason': 'stop',
      },
    ],
  });

  Future<String> claude() {
    final transport = DemoReplyTransport({
      'content': [
        {'type': 'text', 'text': 'A made-up Claude reply.'},
      ],
      'stop_reason': 'end_turn',
    });
    return _ask(
      ClaudeProvider(baseUrl: 'https://demo.invalid', transport: transport),
      transport,
    );
  }

  Future<String> custom() {
    final transport = DemoReplyTransport({'answer': 'A made-up custom reply.'});
    LLMResponse read(String body) => LLMResponse(
      parts: [TextPart((jsonDecode(body) as Map)['answer'] as String)],
    );
    return _ask(
      CustomLLMProvider(
        CustomLLMSpec(
          buildRequest: (request, {required stream}) => CustomHttpRequest(
            url: 'https://demo.invalid/ask',
            body: jsonEncode({'question': request.messages.last.text}),
          ),
          readResponse: read,
          // Here the whole reply is one line.
          newStreamReader: () => (line) {
            final response = read(line);
            return [TextDelta(response.content), StreamDone(response)];
          },
        ),
        transport: transport,
      ),
      transport,
    );
  }

  static final _hello = LLMRequest(
    model: 'demo',
    messages: [LLMMessage.fromText(MessageRole.user, 'hello')],
  );

  Future<String> _ask(
    LLMProvider provider,
    DemoReplyTransport transport,
  ) async {
    final response = await provider.complete(_hello);
    return '${response.content}\nAsked ${transport.requested}';
  }
}

/// A tiny stand-in for an embedding service: how often each vowel occurs.
class _VowelEmbeddings implements EmbeddingProvider {
  @override
  Future<Embedding> embed(String text) async {
    final values = [
      for (final vowel in 'aeiou'.split(''))
        vowel.allMatches(text.toLowerCase()).length.toDouble(),
    ];
    return Embedding(values: values, dimensions: values.length);
  }
}

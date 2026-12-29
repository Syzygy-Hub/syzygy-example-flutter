import 'dart:convert';

import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';

/// Answers each request with the next of [replies], and keeps what was asked.
class ScriptedProvider implements LLMProvider {
  ScriptedProvider(this.replies);

  /// The last one repeats.
  final List<List<LLMStreamEvent> Function()> replies;
  final requests = <LLMRequest>[];

  @override
  Stream<LLMStreamEvent> stream(LLMRequest request) async* {
    final index = requests.length;
    requests.add(request);
    final reply = index < replies.length ? replies[index] : replies.last;
    for (final event in reply()) {
      yield event;
    }
  }

  @override
  Future<LLMResponse> complete(LLMRequest request) =>
      throw UnimplementedError();
}

List<LLMStreamEvent> textReply(String text) => [
  TextDelta(text),
  StreamDone(LLMResponse(parts: [TextPart(text)])),
];

List<LLMStreamEvent> toolReply(
  String name,
  Map<String, Object?> arguments, {
  String id = 'call',
}) => [
  StreamDone(
    LLMResponse(
      toolCalls: [
        ToolCall(
          id: id,
          name: name,
          arguments: JsonObject.from(arguments).value,
        ),
      ],
    ),
  ),
];

/// Stands in for the AI services: one made-up answer, and what was asked.
class FakeAiTransport implements AITransport {
  int status = 200;
  String body = '';
  final requests = <AITransportRequest>[];

  Map<String, dynamic> get lastBody =>
      jsonDecode(utf8.decode(requests.last.body)) as Map<String, dynamic>;

  @override
  Future<AITransportResponse> send(AITransportRequest request) async {
    requests.add(request);
    return AITransportResponse(
      status: status,
      headers: const {},
      body: Stream.value(utf8.encode(body)),
    );
  }
}

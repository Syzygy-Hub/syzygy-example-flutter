import 'dart:convert';

import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';

/// Answers a chat completion request with a server-sent event stream, one word
/// at a time. Needs no network and no API key.
class FakeLlmTransport implements AITransport {
  const FakeLlmTransport({this.delay = const Duration(milliseconds: 250)});

  static const reply =
      'Syzygy is when three or more bodies line up. This reply is made inside '
      'the app and arrives one word at a time, the way a real model streams '
      'its answer.';

  /// The wait before each word.
  final Duration delay;

  @override
  Future<AITransportResponse> send(AITransportRequest request) async =>
      AITransportResponse(
        status: 200,
        headers: const {'content-type': 'text/event-stream'},
        body: _events(),
      );

  Stream<List<int>> _events() async* {
    final words = reply.split(' ');
    for (var i = 0; i < words.length; i++) {
      await Future<void>.delayed(delay);
      yield _event({
        'delta': {'content': i == 0 ? words[i] : ' ${words[i]}'},
      });
    }
    yield _event({'delta': <String, Object>{}, 'finish_reason': 'stop'});
    yield utf8.encode('data: [DONE]\n\n');
  }

  static List<int> _event(Map<String, Object> choice) => utf8.encode(
    'data: ${jsonEncode({
      'choices': [choice],
    })}\n\n',
  );
}

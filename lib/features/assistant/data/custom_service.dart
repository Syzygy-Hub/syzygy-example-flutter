import 'dart:convert';

import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';

/// A template for a service that no built-in provider covers. Copy it and
/// change the request and the two readers to what your service expects. It
/// sends no tools.
///
/// - Request: `POST` with `{"model","messages":[{"role","content"}],"stream"}`.
/// - Reply: `{"text"}`. Streamed: lines of `data: {"text"}`, then
///   `data: [DONE]`.
CustomLLMSpec customServiceSpec({
  required String url,
  required ApiKeySupplier apiKey,
}) => CustomLLMSpec(
  buildRequest: (request, {required stream}) async => CustomHttpRequest(
    url: url,
    headers: {'authorization': 'Bearer ${await _read(apiKey)}'},
    body: jsonEncode({
      'model': request.model,
      'messages': [
        for (final message in request.messages)
          {'role': message.role.name, 'content': message.text},
      ],
      'stream': stream,
    }),
  ),
  readResponse: (body) => LLMResponse(
    parts: [TextPart(_text(body))],
    finishReason: FinishReason.stop,
  ),
  newStreamReader: () => (line) {
    if (!line.startsWith('data:')) return const [];
    final data = line.substring('data:'.length).trim();
    // The library fills the empty response with the text that came before.
    return data == '[DONE]'
        ? const [StreamDone(LLMResponse(finishReason: FinishReason.stop))]
        : [TextDelta(_text(data))];
  },
);

String _text(String json) =>
    (jsonDecode(json) as Map<String, dynamic>)['text'] as String;

Future<String> _read(ApiKeySupplier apiKey) async {
  try {
    return await apiKey() ?? '';
  } catch (error) {
    throw AIError(
      AIErrorCode.authentication,
      'The API key could not be read',
      cause: error,
    );
  }
}

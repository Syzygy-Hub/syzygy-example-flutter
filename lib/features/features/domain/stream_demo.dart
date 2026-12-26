import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';

import '../data/fake_api_transport.dart';
import '../data/fake_llm_transport.dart';

enum StreamStatus { idle, streaming, done, cancelled, failed }

/// Streams a reply from [OpenAICompatibleProvider] over a fake transport.
class StreamDemo extends ChangeNotifier {
  StreamDemo({AITransport transport = const FakeLlmTransport()})
    : _provider = OpenAICompatibleProvider(
        baseUrl: '${FakeApiTransport.baseUrl}/v1',
        transport: transport,
      );

  final OpenAICompatibleProvider _provider;

  StreamSubscription<LLMStreamEvent>? _subscription;
  AICancellationToken? _token;
  StreamStatus _status = StreamStatus.idle;
  String _text = '';

  StreamStatus get status => _status;

  /// The reply received so far.
  String get text => _text;

  void start() {
    if (_status == StreamStatus.streaming) return;
    final token = AICancellationToken();
    _token = token;
    _text = '';
    _status = StreamStatus.streaming;
    notifyListeners();
    _subscription = _provider
        .stream(
          LLMRequest(
            messages: [
              LLMMessage.fromText(MessageRole.user, 'What is a syzygy?'),
            ],
            model: 'sample-model',
            cancellationToken: token,
          ),
        )
        .listen(
          (event) {
            switch (event) {
              case TextDelta(:final text):
                _text += text;
              case StreamDone():
                _status = StreamStatus.done;
              default:
                return;
            }
            notifyListeners();
          },
          onError: (Object error) {
            _status = error is AIError && error.code == AIErrorCode.cancelled
                ? StreamStatus.cancelled
                : StreamStatus.failed;
            notifyListeners();
          },
        );
  }

  /// The stream then ends with a `cancelled` [AIError].
  void cancel() => _token?.cancel();

  @override
  void dispose() {
    // Cancelling the subscription aborts the request and sends no more events.
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

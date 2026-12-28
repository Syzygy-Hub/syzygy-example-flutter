import 'dart:async';
import 'dart:convert';

import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';

/// Stands in for a server: answers every request with the same made-up reply,
/// inside the app.
class DemoReplyTransport implements AITransport {
  DemoReplyTransport(this.reply);

  final Object reply;

  /// The address last asked for.
  Uri? requested;

  @override
  Future<AITransportResponse> send(AITransportRequest request) async {
    requested = request.url;
    return AITransportResponse(
      status: 200,
      headers: const {'content-type': 'application/json'},
      body: Stream.value(utf8.encode(jsonEncode(reply))),
    );
  }
}

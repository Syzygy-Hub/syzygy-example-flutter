import 'dart:async';
import 'dart:io';

/// A server inside the app on the loopback address: it answers requests with
/// the headers it got and echoes WebSocket messages. Nothing leaves the device.
class LoopbackServer {
  LoopbackServer._(this._server) {
    _server.listen((request) => unawaited(_answer(request)));
  }

  static Future<LoopbackServer> start() async =>
      LoopbackServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;

  String get httpUrl => 'http://127.0.0.1:${_server.port}/';
  String get socketUrl => 'ws://127.0.0.1:${_server.port}/';

  Future<void> _answer(HttpRequest request) async {
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      socket.listen(socket.add);
      return;
    }
    request.response.write(request.headers.value('x-showcase') ?? 'no header');
    await request.response.close();
  }

  Future<void> close() => _server.close(force: true);
}

import 'dart:convert';
import 'dart:io';

/// A purple square.
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAIAAACQkWg2AAAAFklEQVR42mOIDjpCEmIY1TCq'
    'YfhqAADDHHEQowGx8AAAAABJRU5ErkJggg==';

/// A server inside the app, on the loopback address, so images load without
/// anything leaving the device.
class DemoImageServer {
  DemoImageServer._(this._server) {
    _server.listen(_answer);
  }

  static Future<DemoImageServer> start() async =>
      DemoImageServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;

  /// The address of [path] on this server.
  String url(String path) => 'http://127.0.0.1:${_server.port}/$path';

  Future<void> _answer(HttpRequest request) async {
    final response = request.response;
    try {
      switch (request.uri.path) {
        case '/ok.png':
          response.headers.contentType = ContentType('image', 'png');
          response.add(base64Decode(_png));
        case '/big.png':
          // Declares more than 10 MB; the app refuses before reading.
          response.contentLength = 11 * 1024 * 1024;
          response.add(base64Decode(_png));
          await response.flush();
        case '/elsewhere.png':
          response.statusCode = HttpStatus.found;
          response.headers.set(HttpHeaders.locationHeader, 'ftp://host/a.png');
        default:
          response.statusCode = HttpStatus.notFound;
      }
      await response.close();
    } on Exception {
      // The app hung up, or the body was deliberately left short.
    }
  }

  Future<void> close() => _server.close(force: true);
}

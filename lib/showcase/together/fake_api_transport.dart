import 'dart:convert';
import 'dart:typed_data';

import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

/// An in-app server for the Features screen, so it works offline. It is
/// separate from the login server and never sees the real session.
class FakeApiTransport implements HttpTransport {
  FakeApiTransport({this.latency = const Duration(milliseconds: 300)});

  /// `.invalid` can never resolve, so nothing can leave the device.
  static const host = 'features.invalid';
  static const baseUrl = 'https://$host';

  final Duration latency;

  /// Makes the next `/greeting` request answer with a server error.
  bool failNextGreeting = false;

  int _tokenVersion = 1;

  /// How many times `/auth/refresh` was called.
  int refreshCount = 0;

  /// The only access token `/profile` accepts.
  String get accessToken => 'sample-access-$_tokenVersion';

  /// Stops accepting the current access token.
  void expireAccessToken() => _tokenVersion++;

  @override
  Future<NetworkResponse> send(
    NetworkRequest request,
    Future<void> abort,
  ) async {
    await Future<void>.delayed(latency);
    switch (Uri.parse(request.url).path) {
      case '/greeting':
        if (failNextGreeting) {
          failNextGreeting = false;
          return _json(500, const {});
        }
        return _json(200, const {'message': 'Hello from the fake server'});
      case '/auth/refresh':
        refreshCount++;
        return _json(200, {
          'access_token': accessToken,
          'refresh_token': 'sample-refresh',
          'expires_in': 3600,
        });
      case '/profile':
        return request.headers['Authorization'] == 'Bearer $accessToken'
            ? _json(200, const {'name': 'Demo user'})
            : _json(401, const {});
      default:
        return _json(404, const {});
    }
  }

  static NetworkResponse _json(int status, Map<String, Object> body) =>
      NetworkResponse(
        statusCode: status,
        data: Uint8List.fromList(utf8.encode(jsonEncode(body))),
        headers: const {'content-type': 'application/json'},
      );

  @override
  void close() {}
}

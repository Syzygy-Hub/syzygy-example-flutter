import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

/// A server that accepts `user@example.com` / `secret`.
class FakeServer implements HttpTransport {
  final requests = <NetworkRequest>[];
  bool offline = false;
  int? failWith;
  int refreshStatus = 200;
  int expiresIn = 3600;

  /// How many items `/items` has, and what `/me` answers.
  int itemCount = 45;
  Map<String, Object> user = {'name': 'Sam', 'email': 'user@example.com'};

  /// The status for one path, in place of its normal answer.
  final failPaths = <String, int>{};

  String get paths => requests.map((r) => Uri.parse(r.url).path).join(' ');

  @override
  Future<NetworkResponse> send(
    NetworkRequest request,
    Future<void> abort,
  ) async {
    requests.add(request);
    if (offline) throw const SocketException('offline');
    final uri = Uri.parse(request.url);
    final path = uri.path;
    final failure = failWith ?? failPaths[path];
    if (failure != null) return _json(failure, {});
    final body = utf8.decode(request.body ?? Uint8List(0));
    if (path == '/auth/login') {
      final json = jsonDecode(body) as Map<String, dynamic>;
      return json['email'] == 'user@example.com' && json['password'] == 'secret'
          ? _tokens()
          : _json(401, {});
    }
    if (path == '/auth/refresh') {
      return refreshStatus == 200 ? _tokens() : _json(refreshStatus, {});
    }
    if (path == '/me') return _json(200, user);
    if (path == '/items') {
      final page = int.parse(uri.queryParameters['page']!);
      final size = int.parse(uri.queryParameters['page_size']!);
      final first = (page - 1) * size;
      return _json(200, {
        'items': [
          for (var i = first; i < first + size && i < itemCount; i++)
            {
              'id': '$i',
              'title': 'Real ${i + 1}',
              'created_at': '2026-01-01T00:00:00Z',
            },
        ],
        'page': page,
        'page_size': size,
        'total': itemCount,
      });
    }
    return _json(200, {});
  }

  NetworkResponse _tokens() => _json(200, {
    'access_token': 'access',
    'refresh_token': 'refresh',
    'expires_in': expiresIn,
  });

  static NetworkResponse _json(int status, Map<String, Object> body) =>
      NetworkResponse(
        statusCode: status,
        data: Uint8List.fromList(utf8.encode(jsonEncode(body))),
        headers: const {},
      );

  @override
  void close() {}
}

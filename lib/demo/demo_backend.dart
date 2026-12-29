import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

/// The server inside the app that answers every request in Demo mode.
///
/// It replaces the real transport, so nothing can leave the device. README
/// lists the same endpoints for a real server.
class DemoBackend implements HttpTransport {
  DemoBackend({
    this.delay = defaultDelay,
    this.timeProvider = const SystemTimeProvider(),
  });

  /// `.invalid` can never resolve.
  static const baseUrl = 'https://demo.invalid';
  static const defaultDelay = Duration(milliseconds: 250);
  static const email = 'demo@syzygy.dev';
  static const password = 'demo1234';

  static const _itemCount = 45;
  static const _tokenLifetime = Duration(hours: 1);
  static final _accessToken = RegExp(r'^demo-access\.([0-9a-f]{32})\.(\d+)$');
  static final _refreshToken = RegExp(r'^demo-refresh\.([0-9a-f]{32})$');

  /// The wait before each answer, so that loading states can be seen.
  final Duration delay;

  final TimeProvider timeProvider;
  final _random = Random.secure();

  /// Sessions that signed out. Tokens carry their own session and expiry, so a
  /// demo session is still valid after a restart.
  final _endedSessions = <String>{};

  int get _now => timeProvider.now().millisecondsSinceEpoch;

  @override
  Future<NetworkResponse> send(
    NetworkRequest request,
    Future<void> abort,
  ) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final uri = Uri.parse(request.url);
    if (uri.host != Uri.parse(baseUrl).host) return _json(404, const {});
    return switch ((request.method, uri.path)) {
      (NetworkMethod.post, '/auth/login') => _login(request),
      (NetworkMethod.post, '/auth/refresh') => _refresh(request),
      (NetworkMethod.post, '/auth/logout') => _logout(request),
      (NetworkMethod.get, '/me') => _ifSignedIn(
        request,
        () => _json(200, const {'name': 'Demo User', 'email': email}),
      ),
      (NetworkMethod.get, '/items') => _ifSignedIn(
        request,
        () => _items(uri.queryParameters),
      ),
      _ => _json(404, const {}),
    };
  }

  NetworkResponse _login(NetworkRequest request) {
    final body = jsonDecode(_body(request));
    return body is Map && body['email'] == email && body['password'] == password
        ? _tokens(_newSession())
        : _json(401, const {});
  }

  NetworkResponse _refresh(NetworkRequest request) {
    final token = Uri.splitQueryString(_body(request))['refresh_token'] ?? '';
    final session = _refreshToken.firstMatch(token)?[1];
    return session == null || _endedSessions.contains(session)
        ? _json(401, const {})
        : _tokens(session);
  }

  NetworkResponse _logout(NetworkRequest request) {
    final session = _session(request);
    if (session != null) _endedSessions.add(session);
    return _json(204, null);
  }

  NetworkResponse _items(Map<String, String> query) {
    final page = (int.tryParse(query['page'] ?? '') ?? 1).clamp(1, 1000);
    final size = (int.tryParse(query['page_size'] ?? '') ?? 20).clamp(1, 100);
    final newest = _now - const Duration(minutes: 5).inMilliseconds;
    final first = (page - 1) * size;
    return _json(200, {
      'items': [
        for (var i = first; i < min(first + size, _itemCount); i++)
          {
            'id': '${i + 1}',
            'title': 'Activity ${i + 1}',
            'created_at': DateTime.fromMillisecondsSinceEpoch(
              newest - Duration(hours: i).inMilliseconds,
              isUtc: true,
            ).toIso8601String(),
          },
      ],
      'page': page,
      'page_size': size,
      'total': _itemCount,
    });
  }

  String _newSession() => [
    for (var i = 0; i < 16; i++)
      _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();

  NetworkResponse _tokens(String session) => _json(200, {
    'access_token':
        'demo-access.$session.${_now + _tokenLifetime.inMilliseconds}',
    'refresh_token': 'demo-refresh.$session',
    'expires_in': _tokenLifetime.inSeconds,
  });

  /// The session of a valid access token, else null.
  String? _session(NetworkRequest request) {
    final header = request.headers['Authorization'] ?? '';
    if (!header.startsWith('Bearer ')) return null;
    final match = _accessToken.firstMatch(header.substring(7));
    if (match == null || _endedSessions.contains(match[1])) return null;
    return (int.tryParse(match[2]!) ?? 0) > _now ? match[1] : null;
  }

  NetworkResponse _ifSignedIn(
    NetworkRequest request,
    NetworkResponse Function() answer,
  ) => _session(request) == null ? _json(401, const {}) : answer();

  static String _body(NetworkRequest request) =>
      utf8.decode(request.body ?? Uint8List(0));

  static NetworkResponse _json(int status, Map<String, Object>? body) =>
      NetworkResponse(
        statusCode: status,
        data: Uint8List.fromList(
          utf8.encode(body == null ? '' : jsonEncode(body)),
        ),
        headers: const {'content-type': 'application/json'},
      );

  @override
  void close() {}
}

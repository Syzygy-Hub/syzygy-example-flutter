import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/demo/demo_backend.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';

void main() {
  late FixedTimeProvider clock;
  late DemoBackend backend;

  setUp(() {
    clock = FixedTimeProvider(
      SyzygyTimestamp(DateTime.utc(2026, 3, 5, 12).millisecondsSinceEpoch),
    );
    backend = DemoBackend(delay: Duration.zero, timeProvider: clock);
  });

  void moveClock(Duration by) => clock.fixedTime = SyzygyTimestamp(
    clock.fixedTime.millisecondsSinceEpoch + by.inMilliseconds,
  );

  Future<(int, dynamic)> send(
    NetworkMethod method,
    String path, {
    String body = '',
    String? token,
  }) async {
    final response = await backend.send(
      NetworkRequest(
        url: '${DemoBackend.baseUrl}$path',
        method: method,
        headers: {'Authorization': ?(token == null ? null : 'Bearer $token')},
        body: Uint8List.fromList(utf8.encode(body)),
      ),
      Completer<void>().future,
    );
    final text = utf8.decode(response.data);
    return (response.statusCode, text.isEmpty ? null : jsonDecode(text));
  }

  Future<(int, dynamic)> login([String password = DemoBackend.password]) =>
      send(
        NetworkMethod.post,
        '/auth/login',
        body: jsonEncode({'email': DemoBackend.email, 'password': password}),
      );
  Future<(int, dynamic)> refresh(String token) => send(
    NetworkMethod.post,
    '/auth/refresh',
    body: 'grant_type=refresh_token&refresh_token=$token',
  );
  Future<(int, dynamic)> get(String path, String? token) =>
      send(NetworkMethod.get, path, token: token);

  test('login gives new demo tokens for the demo account only', () async {
    expect((await login('nope')).$1, 401);
    final (status, first) = await login();
    final (_, second) = await login();

    expect(status, 200);
    expect(first['access_token'], matches(r'^demo-access\.[^.]+\.\d+$'));
    expect(first['refresh_token'], matches(r'^demo-refresh\.[^.]+$'));
    expect(first['expires_in'], 3600);
    expect(second['access_token'], isNot(first['access_token']));
  });

  test('/me and /items need a valid token', () async {
    final token = (await login()).$2['access_token'] as String;
    final (status, user) = await get('/me', token);
    expect(status, 200);
    expect(user, {'name': 'Demo User', 'email': 'demo@syzygy.dev'});
    for (final path in ['/me', '/items']) {
      expect((await get(path, null)).$1, 401);
      expect((await get(path, 'demo-access')).$1, 401);
      expect((await get(path, 'a-real-token')).$1, 401);
    }
    moveClock(const Duration(hours: 1));
    expect((await get('/me', token)).$1, 401);
  });

  test('refresh takes its own token only, also after a restart', () async {
    final token = (await login()).$2['refresh_token'] as String;
    expect((await refresh('demo-refresh')).$1, 401);
    expect((await refresh('a-real-token')).$1, 401);

    backend = DemoBackend(delay: Duration.zero, timeProvider: clock);
    final (status, tokens) = await refresh(token);
    expect(status, 200);
    expect((await get('/me', tokens['access_token'] as String)).$1, 200);
  });

  test('logout ends the session', () async {
    final tokens = (await login()).$2;
    final access = tokens['access_token'] as String;
    expect(await send(NetworkMethod.post, '/auth/logout', token: access), (
      204,
      null,
    ));
    expect((await get('/me', access)).$1, 401);
    expect((await refresh(tokens['refresh_token'] as String)).$1, 401);
  });

  test('45 items, newest first, an hour apart', () async {
    final token = (await login()).$2['access_token'] as String;
    final titles = <String>[];
    for (var page = 1; page <= 4; page++) {
      final (_, json) = await get('/items?page=$page&page_size=20', token);
      expect(json['page'], page);
      expect(json['page_size'], 20);
      expect(json['total'], 45);
      titles.addAll([for (final i in json['items']) i['title'] as String]);
      if (page == 1) {
        expect(json['items'][0]['created_at'], '2026-03-05T11:55:00.000Z');
        expect(json['items'][1]['created_at'], '2026-03-05T10:55:00.000Z');
      }
    }
    expect(titles, [for (var i = 1; i <= 45; i++) 'Activity $i']);
  });

  test('each answer waits a little', () {
    expect(DemoBackend().delay, const Duration(milliseconds: 250));
  });

  test('anything else is 404', () async {
    expect((await get('/other', null)).$1, 404);
    expect((await get('/auth/login', null)).$1, 404);
    final other = await backend.send(
      const NetworkRequest(
        url: 'https://api.example.com/me',
        method: NetworkMethod.get,
      ),
      Completer<void>().future,
    );
    expect(other.statusCode, 404);
  });
}

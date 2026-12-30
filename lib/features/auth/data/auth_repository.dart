import 'dart:convert';
import 'dart:typed_data';

import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

import '../../../config/app_server.dart';
import '../domain/auth_repository.dart';

/// [AuthRepository] over the app's REST API; tokens are kept by
/// [TokenAuthProvider].
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AppServer server,
    required NetworkClientProtocol client,
    required TokenAuthProvider authProvider,
  }) : _server = server,
       _client = client,
       _authProvider = authProvider;

  final AppServer _server;
  final NetworkClientProtocol _client;
  final TokenAuthProvider _authProvider;

  @override
  bool get isConfigured => _server.isConfigured;

  @override
  Future<void> login({required String email, required String password}) async {
    if (!isConfigured) {
      throw const AuthFailure(AuthFailureReason.notConfigured);
    }
    final AuthToken token;
    try {
      final response = await _client.execute(
        _post('/auth/login', {'email': email, 'password': password}),
      );
      token = _parseToken(response.data);
    } on HttpNetworkError catch (e) {
      throw AuthFailure(switch (e.statusCode) {
        400 || 401 || 403 => AuthFailureReason.wrongCredentials,
        null
            when e.code == SyzygyErrorCode.networkUnavailable ||
                e.code == SyzygyErrorCode.timeout =>
          AuthFailureReason.offline,
        _ => AuthFailureReason.server,
      });
    } catch (_) {
      // Unreadable response or malformed URL.
      throw const AuthFailure(AuthFailureReason.server);
    }
    _authProvider.authenticate(token);
    await _authProvider.flush();
  }

  @override
  Future<void> logout() async {
    final token = _authProvider.state.token;
    _authProvider.signOut();
    await _authProvider.flush();
    if (token == null || !isConfigured) return;
    // Debug builds may use http, which must never carry the session's tokens.
    try {
      await _client.execute(
        _server.isSecure
            ? _post('/auth/logout', {
                'refresh_token': ?token.refreshToken,
              }, accessToken: token.accessToken)
            : _post('/auth/logout', const {}),
      );
    } catch (_) {
      // The local session is already gone; the server call is best effort.
    }
  }

  NetworkRequest _post(
    String path,
    Map<String, String> body, {
    String? accessToken,
  }) => NetworkRequest(
    url: '${_server.baseUrl}$path',
    method: NetworkMethod.post,
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (accessToken != null) 'Authorization': 'Bearer $accessToken',
    },
    body: Uint8List.fromList(utf8.encode(jsonEncode(body))),
    timeoutSeconds: 15,
  );

  static AuthToken _parseToken(List<int> data) {
    final json = jsonDecode(utf8.decode(data)) as Map<String, dynamic>;
    final access = json['access_token'] as String;
    if (access.isEmpty) throw const FormatException('Empty access_token');
    final expiresIn = json['expires_in'] as num?;
    return AuthToken(
      accessToken: access,
      refreshToken: json['refresh_token'] as String?,
      expiresAt: expiresIn == null
          ? null
          : SyzygyTimestamp(
              DateTime.now().millisecondsSinceEpoch +
                  (expiresIn * 1000).round(),
            ),
    );
  }
}

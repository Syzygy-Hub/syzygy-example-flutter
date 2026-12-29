import 'dart:convert';

import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

import '../config/app_server.dart';

/// Reads JSON from the app's server as the signed-in user.
class ApiClient {
  const ApiClient(this._client, this._server);

  final AuthenticatedNetworkClient _client;
  final AppServer _server;

  /// Gets [path] and turns the answer into a value with [parse]. Every failure
  /// is an [ApiError].
  Future<T> get<T>(
    String path,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    final NetworkResponse response;
    try {
      response = await _client.execute(
        NetworkRequest(
          url: '${_server.baseUrl}$path',
          method: NetworkMethod.get,
          headers: const {'Accept': 'application/json'},
          timeoutSeconds: 15,
        ),
      );
    } on SyzygyError catch (error) {
      throw switch (error.code) {
        SyzygyErrorCode.networkUnavailable => ApiError.offline,
        SyzygyErrorCode.timeout => ApiError.timeout,
        SyzygyErrorCode.unauthenticated => ApiError.sessionEnded,
        _ => ApiError.server,
      };
    }
    try {
      return parse(
        jsonDecode(utf8.decode(response.data)) as Map<String, dynamic>,
      );
    } catch (_) {
      // A wrong type in the answer is a TypeError, not an Exception.
      throw ApiError.unreadable;
    }
  }
}

/// Why loading data failed, in words fit for the screen.
enum ApiError implements SyzygyError {
  offline(
    SyzygyErrorCode.networkUnavailable,
    'You appear to be offline. Check your connection and try again.',
  ),
  timeout(
    SyzygyErrorCode.timeout,
    'The server took too long to answer. Please try again.',
  ),
  sessionEnded(
    SyzygyErrorCode.unauthenticated,
    'Your session has ended. Please sign in again.',
  ),
  server(
    SyzygyErrorCode.serverError,
    'The server had a problem. Please try again later.',
  ),
  unreadable(
    SyzygyErrorCode.decodingFailed,
    "The server's answer could not be read.",
  );

  const ApiError(this.code, this.message);

  @override
  final SyzygyErrorCode code;
  @override
  final String message;
  @override
  SyzygyErrorSeverity get severity => SyzygyErrorSeverity.error;
  @override
  Object? get underlyingError => null;
}

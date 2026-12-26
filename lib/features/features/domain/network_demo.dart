import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

import '../data/fake_api_transport.dart';

sealed class NetworkDemoState {
  const NetworkDemoState();
}

final class NetworkIdle extends NetworkDemoState {
  const NetworkIdle();
}

final class NetworkLoading extends NetworkDemoState {
  const NetworkLoading();
}

final class NetworkSuccess extends NetworkDemoState {
  const NetworkSuccess(this.message);

  final String message;
}

final class NetworkFailure extends NetworkDemoState {
  const NetworkFailure(this.message);

  final String message;
}

/// One request through [HttpNetworkClient], with a server error on demand.
class NetworkDemo extends ChangeNotifier {
  NetworkDemo({FakeApiTransport? server})
    : _server = server ?? FakeApiTransport();

  final FakeApiTransport _server;

  // No automatic retries, so that the error and the Retry button can be seen.
  late final HttpNetworkClient _client = HttpNetworkClient(
    transport: _server,
    maxRetries: 0,
  );

  NetworkDemoState _state = const NetworkIdle();
  NetworkDemoState get state => _state;

  bool _disposed = false;

  Future<void> load({bool serverError = false}) async {
    if (_state is NetworkLoading) return;
    _server.failNextGreeting = serverError;
    _emit(const NetworkLoading());
    try {
      final response = await _client.execute(
        const NetworkRequest(
          url: '${FakeApiTransport.baseUrl}/greeting',
          method: NetworkMethod.get,
        ),
      );
      final json =
          jsonDecode(utf8.decode(response.data)) as Map<String, dynamic>;
      _emit(NetworkSuccess(json['message'] as String));
    } on HttpNetworkError catch (e) {
      final status = e.statusCode;
      _emit(
        NetworkFailure(
          status == null
              ? 'The request could not be sent.'
              : 'The server had a problem (HTTP $status).',
        ),
      );
    }
  }

  void _emit(NetworkDemoState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _client.dispose();
    super.dispose();
  }
}

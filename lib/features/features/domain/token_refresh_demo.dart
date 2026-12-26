import 'package:flutter/foundation.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

import '../data/fake_api_transport.dart';

/// What one batch of requests did.
class BatchResult {
  const BatchResult({
    required this.sent,
    required this.succeeded,
    required this.refreshes,
  });

  final int sent;
  final int succeeded;
  final int refreshes;
}

/// Concurrent requests through [AuthenticatedNetworkClient] with an expired
/// token. It has its own [TokenAuthProvider] that keeps its sample token in
/// memory, so the signed-in session is not touched.
class TokenRefreshDemo extends ChangeNotifier {
  TokenRefreshDemo({FakeApiTransport? server})
    : _server = server ?? FakeApiTransport() {
    _setToken(expired: false);
  }

  static const requestCount = 5;

  final FakeApiTransport _server;
  late final HttpNetworkClient _client = HttpNetworkClient(
    transport: _server,
    maxRetries: 0,
  );
  late final TokenAuthProvider _auth = TokenAuthProvider(
    storage: SecureStorageProvider(adapter: _MemoryStore()),
    refreshClient: _client,
    refreshConfig: const TokenRefreshConfig(
      endpoint: '${FakeApiTransport.baseUrl}/auth/refresh',
    ),
  );
  late final AuthenticatedNetworkClient _authenticated =
      AuthenticatedNetworkClient(_client, _auth, const [FakeApiTransport.host]);

  bool _expired = false;
  bool _busy = false;
  BatchResult? _result;
  bool _disposed = false;

  bool get isExpired => _expired;
  bool get isBusy => _busy;
  BatchResult? get result => _result;

  void expireToken() {
    if (_busy) return;
    _server.expireAccessToken();
    _setToken(expired: true);
    _result = null;
    notifyListeners();
  }

  Future<void> sendRequests() async {
    if (_busy) return;
    _busy = true;
    _result = null;
    notifyListeners();
    final refreshesBefore = _server.refreshCount;
    final outcomes = await Future.wait([
      for (var i = 0; i < requestCount; i++) _fetchProfile(),
    ]);
    if (_disposed) return;
    _busy = false;
    _expired = _auth.state is! Authenticated;
    _result = BatchResult(
      sent: requestCount,
      succeeded: outcomes.where((ok) => ok).length,
      refreshes: _server.refreshCount - refreshesBefore,
    );
    notifyListeners();
  }

  Future<bool> _fetchProfile() async {
    try {
      await _authenticated.execute(
        const NetworkRequest(
          url: '${FakeApiTransport.baseUrl}/profile',
          method: NetworkMethod.get,
        ),
      );
      return true;
    } on SyzygyError {
      return false;
    }
  }

  void _setToken({required bool expired}) {
    _expired = expired;
    _auth.authenticate(
      AuthToken(
        accessToken: expired ? 'sample-expired' : _server.accessToken,
        refreshToken: 'sample-refresh',
        expiresAt: SyzygyTimestamp(
          DateTime.now().millisecondsSinceEpoch + (expired ? -60000 : 3600000),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _authenticated.dispose();
    _auth.dispose();
    _client.dispose();
    super.dispose();
  }
}

/// Keeps the sample token away from the Keychain / Keystore.
class _MemoryStore implements SecureStoreAdapter {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}

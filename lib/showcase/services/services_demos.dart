import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';
import 'package:syzygy_services_flutter/testing.dart';

import 'loopback_server.dart';

/// An in-app server, so no request leaves the device.
class _FakeServer implements HttpTransport {
  _FakeServer(this.answer);

  final NetworkResponse Function(NetworkRequest request) answer;

  @override
  Future<NetworkResponse> send(
    NetworkRequest request,
    Future<void> abort,
  ) async => answer(request);

  @override
  void close() {}
}

NetworkResponse _json(int status, [Map<String, Object> body = const {}]) =>
    NetworkResponse(
      statusCode: status,
      data: Uint8List.fromList(utf8.encode(jsonEncode(body))),
      headers: const {},
    );

class _Lines extends LoggerProtocol {
  final entries = <LogEntry>[];

  @override
  void log(LogEntry entry) => entries.add(entry);
}

/// Adds a header to every request, as an app might do with its version.
class _AddHeader implements RequestInterceptor {
  @override
  Future<NetworkRequest> intercept(NetworkRequest request) async =>
      NetworkRequest(
        url: request.url,
        method: request.method,
        headers: {...request.headers, 'x-showcase': 'added by an interceptor'},
        body: request.body,
        timeoutSeconds: request.timeoutSeconds,
      );
}

class _FakeBiometrics implements BiometricAuthenticator {
  @override
  bool isAvailable() => true;

  @override
  Future<bool> authenticate(String reason) async => true;
}

/// State behind the Services showcase. Servers, stores, sockets and detectors
/// are fakes; only the file demo touches the device, in a temporary folder.
class ServicesDemos {
  ServicesDemos() {
    _socket.messages.listen((message) {
      if (message is WebSocketTextMessage) _echoes.add(message.text);
    });
    _stopListening = _push.addReceivedListener(
      (payload) => _pushLog.add('got ${payload.title}'),
    );
    _push.addTapListener((payload) => _pushLog.add('open ${payload.route}'));
    reported.report(ConnectivityState.connected);
  }

  // Networking

  int _failures = 0;
  final _backoff = RecordingBackoffClock();
  late final BackoffClock _clockForRetries = _backoff.call;
  late final _client = HttpNetworkClient(
    transport: _FakeServer((request) {
      if (request.url.endsWith('/missing')) return _json(404);
      if (_failures == 0) return _json(200);
      _failures--;
      return _json(503);
    }),
    backoffClock: _clockForRetries,
  );

  Future<String> get(String path, {int failures = 0}) async {
    _failures = failures;
    _backoff.durations.clear();
    try {
      final response = await _client.get('https://api.invalid/$path');
      return 'HTTP ${response.statusCode} after ${_backoff.durations.length} retries';
    } on HttpNetworkError catch (error) {
      return '${error.message}: ${error.code}';
    }
  }

  /// The longest random wait grows with each attempt.
  String backoff() => [
    for (var attempt = 0; attempt < 4; attempt++)
      'Retry ${attempt + 1} waits ${backoffDelay(attempt).inMilliseconds} ms',
  ].join('\n');

  /// Real HTTP, to a server inside the app.
  Future<String> realRequest() async {
    final server = await LoopbackServer.start();
    final transport = IoHttpTransport();
    final client = HttpNetworkClient(
      transport: transport,
      interceptors: [_AddHeader()],
      maxRetries: 0,
    );
    try {
      final response = await client.get(server.httpUrl);
      return 'The server got: ${utf8.decode(response.data)}';
    } finally {
      client.dispose();
      transport.close();
      await server.close();
    }
  }

  // Storage

  static const _note = StorageKey<String>(
    'showcase.note',
    StringStorageCodec(),
  );
  final _store = SecureStorageProvider(adapter: InMemoryStoreAdapter());

  Future<String> save(String input) async {
    await _store.set(input.isEmpty ? 'a note' : input, _note);
    return read();
  }

  Future<String> read() async => 'Stored: ${await _store.get(_note) ?? 'none'}';

  Future<String> clear() async {
    await _store.clear();
    return read();
  }

  // Authentication

  final _tokens = InMemoryStoreAdapter();
  int _version = 1;
  bool _reject = false;
  late final _authClient = HttpNetworkClient(
    transport: _FakeServer((request) {
      if (request.url.endsWith('/token')) {
        return _reject
            ? _json(401)
            : _json(200, {
                'access_token': 'sample-${++_version}',
                'expires_in': 3600,
              });
      }
      return _json(200);
    }),
  );
  late final _auth = TokenAuthProvider(
    storage: SecureStorageProvider(adapter: _tokens),
    refreshConfig: const TokenRefreshConfig(
      endpoint: 'https://auth.invalid/token',
      encoding: TokenRequestEncoding.json,
    ),
    refreshClient: _authClient,
    biometrics: _FakeBiometrics(),
  );
  late final _api = AuthenticatedNetworkClient(_authClient, _auth, const [
    'api.invalid',
  ]);

  String _authState() =>
      '${_auth.state.runtimeType}, stored: '
      '${_tokens.entries['auth.accessToken'] ?? 'none'}';

  Future<String> signIn() async {
    _auth.authenticate(
      const AuthToken(
        accessToken: 'sample-expired',
        refreshToken: 'sample-refresh',
        expiresAt: SyzygyTimestamp(0),
      ),
    );
    await _auth.flush();
    return _authState();
  }

  Future<String> callApi() async {
    await _api.execute(
      const NetworkRequest(
        url: 'https://api.invalid/me',
        method: NetworkMethod.get,
      ),
    );
    return 'Called. ${_authState()}';
  }

  /// The stored token shown is the new one: refresh waits for the write.
  Future<String> refresh({bool reject = false}) async {
    _reject = reject;
    try {
      await _auth.refresh();
      return 'Refreshed. ${_authState()}';
    } on TokenRefreshNotConfiguredError {
      return 'There is no refresh token. Sign in first.';
    } on TokenRefreshFailedError catch (error) {
      return 'HTTP ${error.statusCode}: ${error.reason}. ${_authState()}';
    }
  }

  /// A made-up token that ended in 1970.
  String checkJwt() {
    String part(Map<String, Object> json) =>
        base64Url.encode(utf8.encode(jsonEncode(json)));
    final token = '${part({'alg': 'none'})}.${part({'exp': 1})}.';
    return 'Expired: ${jwtIsExpired(token)}';
  }

  Future<String> signOut() async {
    _auth.signOut();
    await _auth.flush();
    return _authState();
  }

  Future<String> biometric() async =>
      'Fake prompt said '
      '${await _auth.authenticateWithBiometric('Try it') ? 'yes' : 'no'}';

  // Files

  final FileProvider _files = IoFileProvider();
  late final _folder =
      '${_files.tempDirectoryPath}/syzygy_showcase_$pid-$hashCode';
  late final _file = '$_folder/note.txt';

  Future<String> writeFile(String input) async {
    final text = input.isEmpty ? 'hello' : input;
    await _files.writeBytes(_file, utf8.encode(text));
    return readFile();
  }

  Future<String> readFile() async => _files.exists(_file)
      ? 'File: ${utf8.decode(await _files.readBytes(_file))}'
      : 'No file';

  Future<String> deleteFile() async {
    if (_files.exists(_file)) await _files.delete(_file);
    return readFile();
  }

  // Push

  final PushPlatformAdapter _platform = StubPushAdapter(token: 'sample-device');
  late final PushProvider _push = AdapterPushProvider(adapter: _platform);
  late final PushUnsubscribe _stopListening;
  final _pushLog = <String>[];

  /// The test double, set to say no.
  Future<String> refusePush() async {
    final push = InMemoryPushProvider(granted: false);
    final granted = await push.requestPermission();
    push.dispose();
    return 'Allowed: $granted, token: ${push.deviceToken ?? 'none'}';
  }

  Future<String> allowPush() async {
    await _push.requestPermission();
    return 'Token: ${_push.deviceToken}';
  }

  String receivePush() {
    final NotificationPayload payload = _push.handleNotification({
      'title': 'Sample',
      'body': 'body',
    });
    return '${_pushLog.last}: ${payload.body}';
  }

  String tapPush() {
    _push.handleNotificationTap({
      'data': {'route': '/settings'},
    });
    return _pushLog.last;
  }

  Future<String> unregisterPush() async {
    await _push.unregister();
    return 'Token: ${_push.deviceToken ?? 'none'}';
  }

  // Device

  late final DeviceProvider _device = IoDeviceProvider(
    InMemoryStorageProvider(),
    appVersion: '3.5.7',
  );

  Future<String> deviceInfo() async =>
      'ID: ${await _device.deviceId}\n${_device.platform}, '
      'app ${_device.appVersion}, simulator: ${_device.isSimulator}\n'
      '${_device.osVersion}';

  // Remote config

  final _clock = FixedTimeProvider(const SyzygyTimestamp(0));
  int _serverLimit = 20;
  late final RemoteConfigProvider _config = NetworkRemoteConfigProvider(
    client: HttpNetworkClient(
      transport: _FakeServer((_) => _json(200, {'limit': _serverLimit})),
    ),
    configUrl: 'https://config.invalid/config.json',
    defaults: const {'limit': 10},
    timeProvider: _clock,
  );

  String readConfig() => 'limit: ${_config.getInt('limit')}';

  Future<String> fetchConfig() async {
    await _config.fetch();
    return readConfig();
  }

  String changeServer() {
    _serverLimit += 10;
    return 'Server now says $_serverLimit. App ${readConfig()}';
  }

  String advanceHour() {
    _clock.fixedTime = SyzygyTimestamp(
      _clock.fixedTime.millisecondsSinceEpoch + 3600000,
    );
    return 'Fake clock moved on an hour';
  }

  Future<String> inMemoryConfig() async {
    final config = InMemoryRemoteConfigProvider(
      defaults: const {'limit': 1, 'name': 'default'},
      remoteValues: const {'limit': 5},
    );
    final before = config.getInt('limit');
    await config.fetch();
    return 'limit: $before, then ${config.getInt('limit')}. '
        'name: ${config.getString('name')}';
  }

  // Analytics

  final _analytics = InMemoryAnalyticsProvider();

  /// What the console provider prints. It is silent in release builds.
  String printAnalytics() {
    final lines = <String>[];
    final ServicesAnalyticsProvider analytics = ConsoleAnalyticsProvider(
      logger: lines.add,
    )..trackScreen('showcase');
    return lines.isEmpty
        ? 'Nothing: this is a release build'
        : 'Session ${analytics.sessionId.substring(0, 8)}\n${lines.join('\n')}';
  }

  String trackScreen() {
    _analytics.trackScreen('showcase');
    return 'Events: ${_analytics.events.length}, last: '
        '${_analytics.events.last.name}';
  }

  String resetAnalytics() {
    _analytics.reset();
    return 'Events: ${_analytics.events.length}, new session';
  }

  // Crash reporting

  final _crashes = InMemoryCrashReporter();

  String breadcrumb(String input) {
    _crashes.leaveBreadcrumb(input.isEmpty ? 'tapped' : input);
    final Breadcrumb last = _crashes.breadcrumbs.last;
    return 'Breadcrumbs: ${_crashes.breadcrumbs.length}, last: ${last.message}';
  }

  /// What the console reporter prints, secrets hidden.
  String printReport() {
    final lines = <String>[];
    runZoned(
      () {
        final CrashReporter reporter = ConsoleCrashReporter()
          ..setCustomKey('password', 'sample');
        reporter.recordError(StateError('sample'));
      },
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => lines.add(line),
      ),
    );
    return lines.join('\n').trim();
  }

  String recordError() {
    _crashes.recordError(StateError('sample'));
    return 'Errors: ${_crashes.errors.length}, '
        'breadcrumbs attached: ${_crashes.breadcrumbs.length}';
  }

  String clearBreadcrumbs() {
    _crashes.clearBreadcrumbs();
    return 'Breadcrumbs: 0';
  }

  // WebSocket

  final _socket = InMemoryWebSocketProvider();
  final _echoes = <String>[];

  Future<String> connect() async {
    await _socket.connect('wss://echo.invalid');
    return _socket.connectionState.name;
  }

  Future<String> sendSocket(String input) async {
    try {
      await _socket.sendText(input.isEmpty ? 'ping' : input);
    } on SyzygyError catch (error) {
      return error.message;
    }
    await Future<void>.delayed(Duration.zero);
    return 'Echo: ${_echoes.last}';
  }

  Future<String> disconnect() async {
    await _socket.disconnect();
    return _socket.connectionState.name;
  }

  /// The real provider, with a server inside the app.
  Future<String> realSocket() async {
    final server = await LoopbackServer.start();
    final socket = DartWebSocketProvider();
    try {
      final reply = socket.messages.first;
      await socket.connect(server.socketUrl);
      await socket.sendText('over a real socket');
      return switch (await reply) {
        WebSocketTextMessage(:final text) => 'Echo: $text',
        WebSocketBinaryMessage(:final data) => 'Echo: ${data.length} bytes',
      };
    } finally {
      socket.dispose();
      await server.close();
    }
  }

  // Redaction

  static const sampleUrl =
      'https://sam:pw@api.invalid/search?q=shoes&otp=123456&key=abc#frag';

  /// A value with a space, which must be hidden to its end.
  static const urlWithSpace =
      'https://api.invalid/login?password=correct horse&page=2';

  /// What a crash report keeps of a text that starts with an address.
  String redactMessage() {
    final crashes = InMemoryCrashReporter()..leaveBreadcrumb(urlWithSpace);
    return crashes.breadcrumbs.single.message;
  }

  /// What a logger is given for a request to [input].
  Future<String> logRequest(String input) async {
    final lines = _Lines();
    final client = HttpNetworkClient(
      transport: _FakeServer((_) => _json(200)),
      logger: lines,
    );
    await client.get(
      input.isEmpty ? sampleUrl : input,
      headers: {'Authorization': 'Bearer sample', 'Accept': 'text/plain'},
    );
    client.dispose();
    final first = lines.entries.first;
    return '${first.message}\n${first.metadata['headers']}';
  }

  // Online/offline

  /// Stands for the app's own detector.
  final reported = ReportedConnectivityProvider();
  bool _offline = false;
  late final _check = urlConnectivityCheck(
    'https://status.invalid',
    transport: _FakeServer((_) {
      if (_offline) throw const SocketException('pretend offline');
      return _json(200);
    }),
  );
  late final _polling = PollingConnectivityProvider(_check);

  void report(ConnectivityState state) {
    _offline = state == ConnectivityState.disconnected;
    reported.report(state);
  }

  Future<String> pollNow() async {
    // A check that began before the switch moved may still be running.
    await _polling.refresh();
    await _polling.refresh();
    return 'Polling detector: ${_polling.state.name}';
  }

  Future<String> checkUrl() async => 'URL check: ${await _check()}';

  void dispose() {
    _client.dispose();
    _api.dispose();
    _auth.dispose();
    _authClient.dispose();
    _stopListening();
    _socket.dispose();
    reported.dispose();
    _polling.dispose();
    final folder = Directory(_folder);
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  }
}

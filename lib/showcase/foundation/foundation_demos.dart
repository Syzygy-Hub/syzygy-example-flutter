import 'dart:convert';
import 'dart:typed_data';

import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';

/// State and fakes behind the Foundation showcase. The fakes are Foundation's
/// own test doubles, so nothing leaves the device.
class FoundationDemos {
  final _opened = const SystemTimeProvider().now();

  final network = MockNetworkClient();
  final storage = MockStorageProvider();
  final auth = MockAuthProvider();
  final analytics = SpyAnalyticsProvider();
  final logger = MockLogger();
  final connectivity = MockConnectivityProvider();
  final socket = MockWebSocketProvider();

  final _launches = StorageKey.integer('launches', defaultValue: 0);
  static const _link = StorageKey<Uri>('link', _UriCodec());

  LoadState<List<String>> _load = const LoadState();
  LoadState<SyzygyPage<int>> _paged = const LoadState();
  int _environment = 0;
  int _errorCase = 0;

  void dispose() {
    network.dispose();
    auth.dispose();
    connectivity.dispose();
    socket.dispose();
  }

  // LoadState

  String startLoading() => _describe(_load = _load.startLoading());

  String succeed() => _describe(_load = _load.succeed(['Ada', 'Grace']));

  String succeedEmpty() =>
      _describe(_load = _load.succeed(const [], isEmpty: true));

  String fail() =>
      _describe(_load = _load.fail(const FoundationTimeoutError()));

  String mapToCount() => _describe(_load.map((names) => names.length));

  String _describe<T>(LoadState<T> state) {
    final name = switch (state) {
      LoadStateLoading() => 'loading',
      LoadStateLoaded() => 'loaded',
      LoadStateEmpty() => 'empty',
      LoadStateFailed() => 'failed',
    };
    return 'State: $name\n'
        'value: ${state.value ?? 'none'}\n'
        'error: ${state.error?.code ?? 'none'}\n'
        'isLoading: ${state.isLoading}';
  }

  // appendPage

  static SyzygyPage<int> _page(int number) {
    const total = 7;
    const size = 3;
    return SyzygyPage(
      items: [
        for (var i = (number - 1) * size; i < number * size && i < total; i++)
          i + 1,
      ],
      totalCount: total,
      pageNumber: number,
      pageSize: size,
    );
  }

  String appendNext() {
    final current = _paged.value;
    if (current != null && !current.hasNextPage) return 'No more pages.';
    return _append((current?.pageNumber ?? 0) + 1);
  }

  String appendRepeat() => _append(_paged.value?.pageNumber ?? 1);

  String appendSkip() => _append((_paged.value?.pageNumber ?? 0) + 2);

  String refreshPages() => _append(1);

  String _append(int number) {
    _paged = appendPage(_paged, _page(number));
    final page = _paged.value;
    return page == null
        ? 'Sent page $number. The list is empty.'
        : 'Sent page $number. Now on page ${page.pageNumber} of '
              '${page.totalPages}: ${page.items.join(', ')}';
  }

  // Errors

  String checkRetryable() => [
    for (final code in const [
      SyzygyErrorCode.timeout,
      SyzygyErrorCode.serverError,
      SyzygyErrorCode.networkUnavailable,
      SyzygyErrorCode.unauthenticated,
      SyzygyErrorCode.notFound,
      SyzygyErrorCode.cancelled,
      SyzygyErrorCode.unknown,
    ])
      '$code: ${code.isRetryable ? 'retry' : 'do not retry'}',
  ].join('\n');

  String storageError() {
    const SyzygyError error = SyzygyStorageError(
      code: SyzygyErrorCode.decodingFailed,
      message: 'Stored value is damaged',
    );
    return '${error.code}, ${error.severity.name}: ${error.message}. '
        'Retryable: ${error.isRetryable}';
  }

  String foundationError() {
    const errors = <SyzygyFoundationError>[
      FoundationNetworkError(),
      FoundationAuthError(),
      FoundationNotFoundError(),
      FoundationTimeoutError(),
      FoundationCancelledError(),
      FoundationUnknownError(),
    ];
    final error = errors[_errorCase++ % errors.length];
    final kind = switch (error) {
      FoundationNetworkError() => 'network',
      FoundationAuthError() => 'sign-in',
      FoundationNotFoundError() => 'missing resource',
      FoundationTimeoutError() => 'time limit',
      FoundationCancelledError() => 'cancelled',
      FoundationUnknownError() => 'unclassified',
    };
    return '$kind: ${error.message} (${error.code}, ${error.severity.name}). '
        'Retryable: ${error.isRetryable}';
  }

  // Primitives

  String generateId() => SyzygyID.generate<FoundationDemos>().rawValue;

  String requestPage(String input) {
    final request = PaginationRequest(
      pageNumber: int.tryParse(input) ?? 1,
      pageSize: 3,
    );
    final page = _page(request.pageNumber < 1 ? 1 : request.pageNumber);
    return 'Items: ${page.items.join(', ')}\n'
        'Page ${page.pageNumber} of ${page.totalPages}, '
        'next: ${page.hasNextPage}, previous: ${page.hasPreviousPage}';
  }

  String elapsed() {
    final since = const SystemTimeProvider().since(_opened);
    return 'Open for ${since.totalSeconds.toStringAsFixed(1)} s';
  }

  String fixedTime() {
    final TimeProvider clock = FixedTimeProvider(const SyzygyTimestamp(90000));
    final since = clock.since(const SyzygyTimestamp(0));
    return 'Fixed clock: ${clock.now().secondsSinceEpoch} s, '
        '${since.totalMinutes} minutes after zero';
  }

  String duration() {
    final value = SyzygyDuration.fromHours(1.5);
    return '1.5 hours = ${value.totalMinutes} minutes = '
        '${value.inMilliseconds} ms';
  }

  String validate(String input) {
    final ValidationResult result = const _EmailShapeRule().validate(input);
    final kind = switch (result) {
      Valid() => 'Valid',
      Invalid() => 'Invalid',
    };
    return ['$kind, isValid: ${result.isValid}', ...result.messages].join('\n');
  }

  // Contracts

  Future<String> send({required int status}) async {
    network.responses.add(
      NetworkResponse(
        statusCode: status,
        data: Uint8List.fromList(utf8.encode('{"ok":${status < 400}}')),
      ),
    );
    const request = NetworkRequest(
      url: 'https://example.invalid/items',
      method: NetworkMethod.get,
    );
    // Code that sends requests knows the contract only.
    final NetworkClientProtocol client = network;
    final response = await client.execute(request);
    return '${request.method.value} ${response.statusCode} '
        '${utf8.decode(response.data)}\nSuccess: ${response.isSuccess}';
  }

  Future<String> saveCount() async {
    final StorageProvider provider = storage;
    final count = await provider.get(_launches) ?? 0;
    await provider.set(count + 1, _launches);
    await provider.set(Uri.parse('https://example.invalid/$count'), _link);
    return 'Saved ${count + 1} and ${await provider.get(_link)}';
  }

  /// One key for each built-in codec, and the text each one stores.
  Future<String> saveEveryType() async {
    const text = StorageKey('text', StringStorageCodec());
    const whole = StorageKey('whole', IntStorageCodec());
    const decimal = StorageKey('decimal', DoubleStorageCodec());
    const flag = StorageKey('flag', BoolStorageCodec());
    await storage.set('hello', text);
    await storage.set(7, whole);
    await storage.set(2.5, decimal);
    await storage.set(true, flag);
    return [
      for (final key in [text, whole, decimal, flag])
        '${key.identifier}: "${storage.storage[key.identifier]}"',
    ].join('\n');
  }

  Future<String> removeCount() async {
    await storage.remove(_launches);
    return 'Removed. Reads as ${await storage.get(_launches)} (the default).';
  }

  Future<String> readDamaged() async {
    storage.setEncoded(_launches.identifier, 'not a number');
    try {
      return 'Read ${await storage.get(_launches)}';
    } on SyzygyError catch (error) {
      return '${error.code}: ${error.message}';
    }
  }

  String signIn() {
    auth.authenticate(Fixtures.authToken());
    return _authState();
  }

  Future<String> refreshToken() async {
    final token = await auth.refresh();
    return 'Refreshed (${auth.refreshCallCount}). Expired: ${token.isExpired}';
  }

  String signOut() {
    auth.signOut();
    return _authState();
  }

  String _authState() => _describeAuth(auth);

  static String _describeAuth(AuthProvider provider) {
    final AuthState state = provider.state;
    final kind = switch (state) {
      Authenticated() => 'Signed in.',
      Unauthenticated() => 'Signed out.',
      AuthExpired() => 'Session expired.',
      Refreshing() => 'Refreshing.',
    };
    return '$kind isAuthenticated: ${state.isAuthenticated}';
  }

  String track() {
    final AnalyticsProvider provider = analytics;
    provider.track(
      AnalyticsEvent(
        name: 'showcase_tap',
        properties: const {
          'count': AnalyticsValue.integer(1),
          'price': AnalyticsValue.decimal(2.5),
          'demo': AnalyticsValue.boolean(true),
          'tags': AnalyticsValue.list([AnalyticsValue.string('new')]),
          'cart': AnalyticsValue.object({'id': AnalyticsValue.string('c1')}),
        },
      ),
    );
    final last = analytics.trackedEvents.last;
    final properties = [
      for (final MapEntry(:key, :value) in last.properties.entries)
        '$key: ${_kind(value)} $value',
    ];
    return 'Tracked ${analytics.trackedEvents.length}: ${last.name}\n'
        '${properties.join('\n')}';
  }

  static String _kind(AnalyticsValue value) => switch (value) {
    AnalyticsString() => 'string',
    AnalyticsInteger() => 'integer',
    AnalyticsDecimal() => 'decimal',
    AnalyticsBoolean() => 'boolean',
    AnalyticsList() => 'list',
    AnalyticsObject() => 'object',
  };

  String identify() {
    analytics.identify('demo-user', const {
      'plan': AnalyticsValue.string('pro'),
    });
    return 'Identified ${analytics.identifiedUsers.last.userId}.';
  }

  String resetAnalytics() {
    analytics.reset();
    return 'Reset called ${analytics.resetCallCount} time(s).';
  }

  String log(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        logger.debug('Debug message');
      case LogLevel.info:
        logger.info('Info message', metadata: const {'screen': 'showcase'});
      case LogLevel.warning:
        logger.warning('Warning message');
      case LogLevel.error:
        logger.error('Error message');
      case LogLevel.critical:
        logger.critical('Critical message');
    }
    final entry = logger.entries.last;
    return 'Entries: ${logger.entries.length}. Latest: ${entry.level.name} '
        '"${entry.message}" ${entry.metadata}';
  }

  String toggleConnection() {
    connectivity.setState(
      connectivity.isConnected
          ? ConnectivityState.disconnected
          : ConnectivityState.connected,
    );
    final ConnectivityProvider provider = connectivity;
    return '${provider.state.name}, connected: ${provider.isConnected}';
  }

  Future<String> connectSocket() async {
    await socket.connect('wss://example.invalid');
    return _socketState(socket);
  }

  Future<String> sendSocket(String input) async {
    final text = input.isEmpty ? 'hello' : input;
    try {
      await socket.sendText(text);
    } on WebSocketError catch (error) {
      return '${error.code}: ${error.message}';
    }
    final Future<WebSocketMessage> reply = socket.messages.first;
    socket.receive(WebSocketTextMessage('echo: $text'));
    return switch (await reply) {
      WebSocketTextMessage(:final text) => 'Received "$text"',
      WebSocketBinaryMessage(:final data) => 'Received ${data.length} bytes',
    };
  }

  Future<String> disconnectSocket() async {
    await socket.disconnect();
    return _socketState(socket);
  }

  static String _socketState(WebSocketProvider provider) {
    final WebSocketConnectionState state = provider.connectionState;
    return 'State: ${state.name}';
  }

  // Shared types

  String nextEnvironment() {
    final value = SyzygyEnvironment
        .values[_environment++ % SyzygyEnvironment.values.length];
    return '$value: debug ${value.isDebug}, production ${value.isProduction}';
  }

  String configuration() {
    const SyzygyConfiguration config = _ShowcaseConfiguration();
    final build = config.buildInfo;
    return '${build.appName} ${build.version} (${build.buildNumber})\n'
        '${build.bundleId}\n${config.environment} ${config.baseURL}';
  }

  String version() {
    const previous = SyzygyVersion(3, 5, 0);
    final newer = SyzygyVersion.current.compareTo(previous) > 0;
    return 'Foundation ${SyzygyVersion.current}, newer than $previous: $newer';
  }

  // Testing support

  String fixtures() {
    final FixtureProvider<String> custom = _NameFixture();
    return '${Fixtures.syzygyId<FoundationDemos>()}\n'
        '${Fixtures.networkRequest().url}\n'
        '${Fixtures.networkResponse().statusCode}, '
        '${Fixtures.analyticsEvent().name}, '
        '${Fixtures.logEntry().message}, '
        '${Fixtures.syzygyVersion()}, ${custom.fixture()}';
  }
}

class _UriCodec extends StorageCodec<Uri> {
  const _UriCodec();

  @override
  String encode(Uri value) => value.toString();

  @override
  Uri decode(String encoded) => Uri.parse(encoded);
}

class _EmailShapeRule extends ValidationRule<String> {
  const _EmailShapeRule();

  @override
  ValidationResult validate(String value) => value.contains('@')
      ? const Valid()
      : const Invalid(['Enter an address with an @.']);
}

class _ShowcaseConfiguration implements SyzygyConfiguration {
  const _ShowcaseConfiguration();

  @override
  SyzygyEnvironment get environment => SyzygyEnvironment.debug;

  @override
  String get baseURL => 'https://example.invalid';

  @override
  SyzygyBuildInfo get buildInfo => const SyzygyBuildInfo(
    appName: 'Showcase',
    bundleId: 'com.example.showcase',
    buildNumber: '1',
    version: '1.0.0',
  );

  @override
  SyzygyVersion get version => SyzygyVersion.current;
}

class _NameFixture implements FixtureProvider<String> {
  @override
  String fixture() => 'custom fixture';
}

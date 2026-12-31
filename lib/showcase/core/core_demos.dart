import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';

class _Greeter {
  _Greeter(this.number);
  final int number;
}

class _Loop {}

class _DemoRoute implements SyzygyRoute {
  _DemoRoute(this.path, [this.parameters = const {}]);

  @override
  final String path;

  @override
  final Map<String, String> parameters;

  @override
  String toString() => parameters.isEmpty ? path : '$path $parameters';
}

class _MembersOnly implements RouteGuard {
  bool signedIn = false;

  @override
  bool canNavigate(SyzygyRoute to) => signedIn || to.path != '/members';
}

class _Lines implements LogDestination {
  final lines = <String>[];

  @override
  void write(
    String message,
    LogLevel level,
    Map<String, String> metadata, {
    required SyzygyTimestamp timestamp,
    Object? error,
  }) => lines.add(
    '${level.name} at ${timestamp.millisecondsSinceEpoch}: $message',
  );
}

class _Observer implements AppLifecycleObserver {
  final seen = <String>[];

  @override
  void onLifecycleChange(SyzygyAppLifecycleState state) => seen.add(state.name);
}

/// State behind the Core showcase. Everything runs in memory.
class CoreDemos {
  CoreDemos() {
    _lifecycle.addObserver(_observer);
    _router
      ..addGuard(_guard)
      ..push(_DemoRoute('/home'));
    _links
      ..register('/user/:id', (p) => _DemoRoute('/user', p))
      ..register('/settings', (_) => _DemoRoute('/settings'));
    _subscription = _bus.subscribe<String>(_received.add);
    _selection = _store.select((n) => n.isEven).listen(_parity.add);
  }

  static const _delay = Duration(milliseconds: 200);

  // Errors

  String showErrors() {
    const count = ConfigKey<int>('count', defaultValue: 0);
    final config = ConfigRegistry()
      ..set<Object?>(const ConfigKey('count', defaultValue: null), 'ten');
    final disposed = SyzygyContainer()..dispose();
    final loop = SyzygyContainer()
      ..register<_Loop>(Lifetime.transient, (c) => c.resolve<_Loop>());
    return [
      _caught(() => config.get<int>(count)),
      _caught(() => SyzygyContainer().resolve<_Loop>()),
      _caught(() => loop.resolve<_Loop>()),
      _caught(() => disposed.resolve<_Loop>()),
    ].join('\n');
  }

  String _caught(void Function() run) {
    try {
      run();
      return 'No error';
    } on SyzygyError catch (error) {
      return '${error.code} (${error.severity.name}, '
          'retryable: ${error.isRetryable})';
    }
  }

  // Configuration

  static const _url = ConfigKey<String>(
    'api_url',
    defaultValue: 'default.test',
  );
  final _config = ConfigRegistry(environment: SyzygyEnvironment.debug)
    ..setForEnvironment(_url, 'staging.test', SyzygyEnvironment.staging);

  String nextEnvironment() {
    const all = SyzygyEnvironment.values;
    _config.switchEnvironment(
      all[(all.indexOf(_config.environment) + 1) % all.length],
    );
    return _readConfig();
  }

  String setGlobal(String input) {
    _config.set(_url, input.isEmpty ? 'global.test' : input);
    return _readConfig();
  }

  String _readConfig() =>
      '${_config.environment.name}: api_url = ${_config.get(_url)}';

  // Dependency injection

  var _built = 0;
  late var _container = _newContainer();

  SyzygyContainer _newContainer() =>
      SyzygyContainer()
        ..register<_Greeter>(Lifetime.singleton, (_) => _Greeter(++_built));

  String resolve(Lifetime lifetime) {
    _container = _newContainer()
      ..register<_Greeter>(lifetime, (_) => _Greeter(++_built));
    final child = _container.createChildContainer();
    final numbers = [
      _container.resolve<_Greeter>().number,
      _container.resolve<_Greeter>().number,
      child.resolve<_Greeter>().number,
    ];
    return '${lifetime.name}: parent ${numbers[0]} and ${numbers[1]}, '
        'child ${numbers[2]}';
  }

  String resetRegistrations() {
    _container.resetRegistrations();
    try {
      _container.resolve<_Greeter>();
      return 'Still registered';
    } on StateError catch (error) {
      return error.message;
    }
  }

  // Event bus

  final _bus = EventBus();
  final _received = <String>[];
  late SubscriptionToken _subscription;

  Future<String> publish(String input) async {
    _bus.publish<String>(input.isEmpty ? 'hello' : input);
    // Delivery is in a microtask queued by publish, so it runs first.
    await Future<void>.microtask(() {});
    return 'Subscribed: ${!_subscription.isCancelled}\n'
        'Received: ${_received.isEmpty ? 'nothing' : _received.join(', ')}';
  }

  String toggleSubscription() {
    if (_subscription.isCancelled) {
      _subscription = _bus.subscribe<String>(_received.add);
      return 'Subscribed';
    }
    _subscription.cancel();
    return 'Cancelled';
  }

  // Feature flags

  static const _flag = FeatureFlag<bool>(
    key: 'new_home',
    defaultValue: false,
    description: 'Show the new home screen',
  );
  final _flags = InMemoryFeatureFlagProvider();

  /// Code that asks for a flag knows the [FeatureFlagProvider] contract only.
  static String _describeFlag(FeatureFlagProvider flags) =>
      '${_flag.description}: ${flags.value(_flag)}';

  String _readFlag() => _describeFlag(_flags);

  String readFlag() => _readFlag();

  String setFlag(bool value) {
    _flags.setValue(_flag, value);
    return _readFlag();
  }

  String overrideFlag() {
    _flags.setOverride(_flag, true);
    return _readFlag();
  }

  String clearFlagOverride() {
    _flags.clearOverride(_flag);
    return _readFlag();
  }

  // Lifecycle

  final _lifecycle = AppLifecycleTracker();
  final _observer = _Observer();

  String transition(SyzygyAppLifecycleState state) {
    _lifecycle.transition(state);
    final at = _lifecycle.lastTransitionAt?.toDateTime();
    return 'State: ${_lifecycle.currentState.name}\n'
        'Observer saw: '
        '${_observer.seen.isEmpty ? 'nothing' : _observer.seen.join(', ')}\n'
        'Last change: ${at == null ? 'none' : at.toIso8601String()}';
  }

  // Logging. The clock is fixed so the timestamps show where they come from.

  final _lines = _Lines();
  late final _logger = Logger(
    timeProvider: FixedTimeProvider(const SyzygyTimestamp(1000)),
  )..addDestination(_lines, minLevel: LogLevel.info);

  /// [ConsoleLogDestination] prints, so it is added in debug builds only.
  bool _printing = false;

  String printToConsole() {
    if (!kDebugMode) return 'Release builds add no console destination';
    if (!_printing) _logger.addDestination(ConsoleLogDestination());
    _printing = true;
    return 'Later messages, debug included, go to the console too';
  }

  String log(LogLevel level) {
    final message = '${level.name} message';
    switch (level) {
      case LogLevel.debug:
        _logger.debug(message);
      case LogLevel.info:
        _logger.info(message);
      case LogLevel.warning:
        _logger.warning(message);
      case LogLevel.error:
        _logger.error(message);
      case LogLevel.critical:
        _logger.critical(message);
    }
    final kept = level >= LogLevel.info;
    return '${level.name} is ${kept ? 'kept' : 'dropped'}. '
        'Kept (info and above):\n'
        '${_lines.lines.isEmpty ? 'nothing' : _lines.lines.join('\n')}';
  }

  // Navigation and deep links

  final _router = SyzygyRouter();
  final _guard = _MembersOnly();
  final _links = DeepLinkParser(ignoredHosts: ['app']);

  String _stack() =>
      'Current: ${_router.currentRoute ?? 'none'}, '
      'depth: ${_router.stackDepth}';

  String push(String path) {
    final allowed = _router.push(_DemoRoute(path));
    return '${allowed ? 'Allowed' : 'Blocked'}. ${_stack()}';
  }

  String replace() {
    _router.replace(_DemoRoute('/replaced'));
    return _stack();
  }

  String pop() {
    _router.pop();
    return _stack();
  }

  String popToRoot() {
    _router.popToRoot();
    return _stack();
  }

  String toggleSignIn() {
    _guard.signedIn = !_guard.signedIn;
    return 'Signed in for the guard: ${_guard.signedIn}';
  }

  String openLink(String input) {
    final url = input.isEmpty ? 'myapp://app/user/42?ref=mail' : input;
    final route = _links.parse(url);
    if (route == null) return 'No match for $url';
    _router.push(route);
    return 'Parsed $url\n${_stack()}';
  }

  // Scheduling

  final _debouncer = Debouncer(_delay);
  final _throttler = Throttler(_delay);
  final SchedulerProtocol _scheduler = DefaultScheduler();
  Completer<String>? _debounced;

  Future<String> debounce() {
    _debounced?.complete('Replaced by a newer call');
    final done = _debounced = Completer<String>();
    var runs = 0;
    for (var call = 1; call <= 3; call++) {
      _debouncer.call(() {
        _debounced = null;
        done.complete('3 calls, ${++runs} run (call $call)');
      });
    }
    return done.future;
  }

  String throttle() {
    var runs = 0;
    for (var call = 0; call < 3; call++) {
      _throttler.call(() => runs++);
    }
    return '3 calls, $runs run';
  }

  Future<String> scheduleAndCancel() async {
    var ran = false;
    final CancellableTask task = _scheduler.schedule(_delay, () => ran = true);
    task.cancel();
    await Future<void>.delayed(_delay * 2);
    return 'Cancelled: ${task.isCancelled}, ran: $ran';
  }

  Future<String> fixedClock() async {
    final clock = FixedTimeProvider(const SyzygyTimestamp(0));
    var ran = false;
    DefaultScheduler(timeProvider: clock).schedule(_delay, () => ran = true);
    await Future<void>.delayed(_delay * 2);
    final before = ran;
    clock.fixedTime = SyzygyTimestamp(_delay.inMilliseconds);
    await Future<void>.delayed(_delay * 2);
    return 'Ran with the clock stopped: $before\n'
        'Ran after moving it on: $ran';
  }

  // State

  static int _add(int count, int step) => count + step;
  static const StateReducer<int, int> _reducer = _add;
  final _store = StateStore<int, int>(0, reducer: _reducer);
  final _parity = <bool>[];
  late final StreamSubscription<bool> _selection;

  Future<String> dispatch(int step) async {
    _store.dispatch(step);
    await Future<void>.delayed(Duration.zero);
    return 'Count: ${_store.state}\n'
        'isEven changes: ${_parity.isEmpty ? 'none' : _parity.join(', ')}';
  }

  // Validation

  String validate(String input) {
    final rules = <String, ValidationResult Function(String)>{
      'Required': RequiredValidator().validate,
      'Min 3': MinLengthValidator(3).validate,
      'Max 20': MaxLengthValidator(20).validate,
      'Email': const EmailValidator().validate,
      'Strict email': const EmailValidator(strict: true).validate,
      'Letters only': RegexValidator.fromSource('[a-z]+').validate,
      'Digits only': RegexValidator(RegExp(r'\d+')).validate,
      'All of min 3 and email': ValidationPipeline([
        MinLengthValidator(3),
        const EmailValidator(),
      ], mode: ValidationMode.collectAll).validate,
    };
    return [
      for (final MapEntry(key: name, value: check) in rules.entries)
        '$name: ${switch (check(input)) {
          Valid() => 'valid',
          Invalid(:final messages) => messages.join(' '),
        }}',
    ].join('\n');
  }

  // Version

  String version() => 'Core ${SyzygyCore.version}';

  void dispose() {
    _bus.dispose();
    _selection.cancel();
    _store.dispose();
    _debouncer.cancel();
    _throttler.cancel();
  }
}

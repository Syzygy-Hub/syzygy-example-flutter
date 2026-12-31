import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Locale, TextEditingController;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter_testing.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import 'demo_image_server.dart';

class _Required extends ValidationRule<String> {
  const _Required();

  @override
  ValidationResult validate(String value) =>
      value.isEmpty ? const Invalid(['Enter a name']) : const Valid();
}

class _AtLeastThree extends ValidationRule<String> {
  const _AtLeastThree();

  @override
  ValidationResult validate(String value) => value.length < 3
      ? const Invalid(['Use at least 3 characters'])
      : const Valid();
}

class _DemoError extends SyzygyError {
  const _DemoError(this.code, this.message);

  @override
  final SyzygyErrorCode code;
  @override
  final String message;
  @override
  SyzygyErrorSeverity get severity => SyzygyErrorSeverity.error;
  @override
  Object? get underlyingError => null;
}

const _timeout = _DemoError(
  SyzygyErrorCode.timeout,
  'The fake server took too long.',
);
const _forbidden = _DemoError(
  SyzygyErrorCode.forbidden,
  'The fake server said no.',
);

/// State behind the UI showcase. Everything is a fake inside the app.
class UiDemos {
  UiDemos({this.pageDelay = const Duration(milliseconds: 400)}) {
    detector.report(ConnectivityState.connected);
  }

  // Forms

  final nameRules = const <ValidationRule<String>>[
    _Required(),
    _AtLeastThree(),
  ];
  final nameController = TextEditingController();
  final form = ValueNotifier<({String name, bool submitted, int round})>((
    name: '',
    submitted: false,
    round: 0,
  ));

  void typeName(String name) => form.value = (
    name: name,
    submitted: form.value.submitted,
    round: form.value.round,
  );

  String submit() {
    final name = form.value.name;
    form.value = (name: name, submitted: true, round: form.value.round);
    final messages = validationMessages(name, nameRules);
    return messages.isEmpty ? 'Valid' : messages.join(', ');
  }

  String resetForm() {
    nameController.clear();
    form.value = (name: '', submitted: false, round: form.value.round + 1);
    return 'Cleared';
  }

  // Screen states

  final screen = ValueNotifier<LoadState<String>>(const LoadState());

  String showScreen(LoadState<String> state, String name) {
    screen.value = state;
    return name;
  }

  String startLoading() => showScreen(const LoadState(), 'Loading');
  String load() =>
      showScreen(screen.value.succeed('Three fake orders'), 'Loaded');
  String showEmpty() => showScreen(const LoadState.empty(), 'Empty');
  String failRetryable() =>
      showScreen(const LoadState.failed(_timeout), 'Failed: retry can help');
  String failFinal() => showScreen(
    const LoadState.failed(_forbidden),
    'Failed: retry cannot help',
  );
  String failRefresh() => showScreen(
    screen.value.succeed('Three fake orders').fail(_timeout),
    'Refresh failed, value kept',
  );

  // Error view

  final error = ValueNotifier<SyzygyError?>(null);

  String showError({required bool retryable}) {
    final shown = retryable ? _timeout : _forbidden;
    error.value = shown;
    return '${shown.code}, retryable: ${shown.isRetryable}';
  }

  void clearError() => error.value = null;

  // Offline banner

  final detector = ReportedConnectivityProvider();

  String report(ConnectivityState state) {
    detector.report(state);
    return 'Detector: ${state.name}';
  }

  // Dates

  static const locales = {
    'US English': Locale('en', 'US'),
    'UK English': Locale('en', 'GB'),
    'Hindi': Locale('hi'),
  };

  /// Flutter has no words for relative times, so the app gives them.
  static final _hindi = const SyzygyStrings().copyWith(
    justNow: 'अभी',
    minutesAgo: (n) => '$n मिनट पहले',
    hoursAgo: (n) => '$n घंटे पहले',
    daysAgo: (n) => '$n दिन पहले',
    inMinutes: (n) => '$n मिनट में',
    inHours: (n) => '$n घंटे में',
    inDays: (n) => '$n दिन में',
  );

  final formatter = ValueNotifier(const SyzygyDateFormatter());
  final locale = ValueNotifier('US English');

  Future<String> chooseLocale(String name) async {
    final chosen = locales[name]!;
    final loaded = await SyzygyDateFormatter.load(
      chosen,
      delegate: GlobalMaterialLocalizations.delegate,
      strings: name == 'Hindi' ? _hindi : const SyzygyStrings(),
    );
    if (_disposed) return '';
    locale.value = name;
    formatter.value = loaded;
    return '$name: ${format(SyzygyDateStyle.medium)}';
  }

  final date = ValueNotifier<DateTime>(DateTime(2026, 3, 5, 14, 30));

  String format(SyzygyDateStyle style, {Duration ago = Duration.zero}) {
    final at = SyzygyTimestamp(date.value.millisecondsSinceEpoch);
    return formatter.value.format(
      timestamp: at,
      style: style,
      now: SyzygyTimestamp(at.millisecondsSinceEpoch + ago.inMilliseconds),
    );
  }

  // Paged list

  final Duration pageDelay;
  final items = ValueNotifier<LoadState<SyzygyPage<int>>>(
    LoadState.loaded(_page(1)),
  );
  bool _failNext = false;
  int _round = 0;

  static SyzygyPage<int> _page(int number) => SyzygyPage(
    items: [for (var i = 0; i < 10; i++) (number - 1) * 10 + i + 1],
    totalCount: 30,
    pageNumber: number,
    pageSize: 10,
  );

  Future<void> loadNext() async {
    final current = items.value;
    final number = (current.value?.pageNumber ?? 0) + 1;
    final round = _round;
    items.value = current.startLoading();
    await Future<void>.delayed(pageDelay);
    if (_disposed || round != _round) return;
    if (_failNext) {
      _failNext = false;
      items.value = items.value.fail(_timeout);
    } else {
      items.value = appendPage(items.value, _page(number));
    }
  }

  String failNextPage() {
    _failNext = true;
    return 'The next page will fail';
  }

  String resetList() {
    _round++;
    _failNext = false;
    items.value = LoadState.loaded(_page(1));
    return 'Back to page 1';
  }

  // Button tracking

  final logger = MockLogger();
  final analytics = SpyAnalyticsProvider();

  String recorded() =>
      'Logged ${logger.entries.length}, '
      'tracked ${analytics.trackedEvents.length}'
      '${logger.entries.isEmpty ? '' : ': ${logger.entries.last.metadata}'}';

  String clearRecorded() {
    logger.clear();
    analytics.trackedEvents.clear();
    return recorded();
  }

  // Images

  final imageLog = MockLogger();
  final image = ValueNotifier<String?>(null);
  Future<DemoImageServer>? _server;

  Future<String> showImage(String path) async {
    final server = await (_server ??= DemoImageServer.start());
    image.value = server.url(path);
    return 'Asked the in-app server for $path';
  }

  String showFileAddress() {
    image.value = 'file:///not-allowed.png';
    return 'Asked for a file address';
  }

  // Phone numbers

  static const countries = [
    PhoneCountry(flagEmoji: '🇮🇳', dialCode: '+91', name: 'India'),
    PhoneCountry(flagEmoji: '🇬🇧', dialCode: '+44', name: 'United Kingdom'),
    PhoneCountry(flagEmoji: '🇺🇸', dialCode: '+1', name: 'United States'),
  ];

  static String describePhone(PhoneNumberValue value) =>
      'Shown: ${value.formatted}\nTo store: ${value.e164}';

  String normalize() {
    const typed = '(+44) 20-7946 0958';
    return '"$typed" becomes ${normalizePhoneNumber(typed)}';
  }

  String phoneTable() => [
    for (final (code, digits) in const [
      ('+1', '5551234567'),
      ('+44', '2079460958'),
      ('+91', '9876543210'),
      ('+49', '12345678'),
    ])
      '$code ${formatPhoneNumber(digits, code)}',
  ].join('\n');

  bool _disposed = false;

  void dispose() {
    _disposed = true;
    nameController.dispose();
    form.dispose();
    screen.dispose();
    detector.dispose();
    date.dispose();
    items.dispose();
    image.dispose();
    error.dispose();
    formatter.dispose();
    locale.dispose();
    _server?.then((server) => server.close());
  }
}

import 'package:flutter/material.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

import '../showcase_entry.dart';
import 'foundation_demos.dart';
import 'showcase_date_formatting.dart';

/// One entry per public Foundation feature.
class FoundationShowcaseScreen extends StatefulWidget {
  const FoundationShowcaseScreen({super.key});

  @override
  State<FoundationShowcaseScreen> createState() =>
      _FoundationShowcaseScreenState();
}

class _FoundationShowcaseScreenState extends State<FoundationShowcaseScreen> {
  final _demos = FoundationDemos();

  @override
  void dispose() {
    _demos.dispose();
    super.dispose();
  }

  String _formatDates(Duration ago) {
    final DateFormatting formatting = ShowcaseDateFormatting(
      MaterialLocalizations.of(context),
      use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final now = SyzygyTimestamp.now();
    final timestamp = SyzygyTimestamp(
      now.millisecondsSinceEpoch - ago.inMilliseconds,
    );
    return [
      for (final style in SyzygyDateStyle.values)
        '${style.name}: '
            '${formatting.format(timestamp: timestamp, style: style, now: now)}',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final demos = _demos;
    return ShowcasePage(
      title: 'Foundation',
      entries: [
        ShowcaseEntry(
          title: 'IDs',
          summary: 'SyzygyID: random identifiers, typed by what they name.',
          actions: [ShowcaseAction('Generate', (_) => demos.generateId())],
        ),
        ShowcaseEntry(
          title: 'Time',
          summary:
              'SyzygyTimestamp from a TimeProvider: SystemTimeProvider, or '
              'FixedTimeProvider in tests.',
          actions: [
            ShowcaseAction('Time open', (_) => demos.elapsed()),
            ShowcaseAction('Fixed clock', (_) => demos.fixedTime()),
          ],
        ),
        ShowcaseEntry(
          title: 'Duration',
          summary: 'SyzygyDuration converts between units.',
          actions: [ShowcaseAction('Convert', (_) => demos.duration())],
        ),
        ShowcaseEntry(
          title: 'Version',
          summary: 'SyzygyVersion: the library version, with comparison.',
          actions: [ShowcaseAction('Show', (_) => demos.version())],
        ),
        ShowcaseEntry(
          title: 'Configuration',
          summary:
              'SyzygyConfiguration, SyzygyBuildInfo and SyzygyEnvironment: what '
              'an app tells the libraries about itself.',
          actions: [
            ShowcaseAction('Show', (_) => demos.configuration()),
            ShowcaseAction('Next environment', (_) => demos.nextEnvironment()),
          ],
        ),
        ShowcaseEntry(
          title: 'Errors',
          summary:
              'SyzygyError has a SyzygyErrorCode, a message and a '
              'SyzygyErrorSeverity. SyzygyStorageError and the six kinds of '
              'SyzygyFoundationError.',
          actions: [
            ShowcaseAction('Next error', (_) => demos.foundationError()),
            ShowcaseAction('Storage error', (_) => demos.storageError()),
          ],
        ),
        ShowcaseEntry(
          title: 'Retryable errors',
          summary: 'SyzygyErrorCode.isRetryable says whether to try again.',
          actions: [
            ShowcaseAction('Check codes', (_) => demos.checkRetryable()),
          ],
        ),
        ShowcaseEntry(
          title: 'Load state',
          summary:
              'LoadState: a screen is loading, loaded, empty or failed, and '
              'keeps its last value on refresh.',
          actions: [
            ShowcaseAction('Start loading', (_) => demos.startLoading()),
            ShowcaseAction('Succeed', (_) => demos.succeed()),
            ShowcaseAction('Succeed empty', (_) => demos.succeedEmpty()),
            ShowcaseAction('Fail', (_) => demos.fail()),
            ShowcaseAction('Map to count', (_) => demos.mapToCount()),
          ],
        ),
        ShowcaseEntry(
          title: 'Paging',
          summary:
              'PaginationRequest asks a fake list of 7 items for a SyzygyPage '
              'of 3. appendPage joins the next page and ignores repeated ones.',
          inputLabel: 'Page number (1 to 3)',
          actions: [
            ShowcaseAction('Request', demos.requestPage),
            ShowcaseAction('Append next', (_) => demos.appendNext()),
            ShowcaseAction('Repeat page', (_) => demos.appendRepeat()),
            ShowcaseAction('Skip ahead', (_) => demos.appendSkip()),
            ShowcaseAction('Page 1 again', (_) => demos.refreshPages()),
          ],
        ),
        ShowcaseEntry(
          title: 'Date formatting',
          summary:
              'The DateFormatting contract and its four SyzygyDateStyles, with '
              'a small formatter written for this showcase.',
          actions: [
            ShowcaseAction(
              '5 minutes ago',
              (_) => _formatDates(const Duration(minutes: 5)),
            ),
            ShowcaseAction(
              '3 days ago',
              (_) => _formatDates(const Duration(days: 3)),
            ),
            ShowcaseAction(
              'In 2 hours',
              (_) => _formatDates(const Duration(hours: -2)),
            ),
          ],
        ),
        ShowcaseEntry(
          title: 'Logging contract',
          summary:
              'LoggerProtocol, LogLevel and LogEntry, kept by a fake logger.',
          actions: [
            for (final level in LogLevel.values)
              ShowcaseAction(level.name, (_) => demos.log(level)),
          ],
        ),
        ShowcaseEntry(
          title: 'Analytics contract',
          summary:
              'AnalyticsProvider, AnalyticsEvent and the typed AnalyticsValue, '
              'recorded by a spy.',
          actions: [
            ShowcaseAction('Track', (_) => demos.track()),
            ShowcaseAction('Identify', (_) => demos.identify()),
            ShowcaseAction('Reset', (_) => demos.resetAnalytics()),
          ],
        ),
        ShowcaseEntry(
          title: 'Storage contract',
          summary:
              'StorageProvider, with a StorageKey and StorageCodec for each '
              'type, over fake in-memory storage.',
          actions: [
            ShowcaseAction('Save', (_) => demos.saveCount()),
            ShowcaseAction('Every codec', (_) => demos.saveEveryType()),
            ShowcaseAction('Remove', (_) => demos.removeCount()),
            ShowcaseAction('Read damaged', (_) => demos.readDamaged()),
          ],
        ),
        ShowcaseEntry(
          title: 'Network contract',
          summary:
              'NetworkClientProtocol, NetworkRequest, NetworkMethod and '
              'NetworkResponse, with a fake client.',
          actions: [
            ShowcaseAction('Get (200)', (_) => demos.send(status: 200)),
            ShowcaseAction('Get (500)', (_) => demos.send(status: 500)),
          ],
        ),
        ShowcaseEntry(
          title: 'WebSocket contract',
          summary:
              'WebSocketProvider, WebSocketMessage and WebSocketError, with a '
              'fake socket that echoes what you send.',
          inputLabel: 'Message',
          actions: [
            ShowcaseAction('Connect', (_) => demos.connectSocket()),
            ShowcaseAction('Send', demos.sendSocket),
            ShowcaseAction('Disconnect', (_) => demos.disconnectSocket()),
          ],
        ),
        ShowcaseEntry(
          title: 'Auth contract',
          summary:
              'AuthProvider, AuthToken and the four AuthStates, with a fake '
              'provider.',
          actions: [
            ShowcaseAction('Sign in', (_) => demos.signIn()),
            ShowcaseAction('Refresh', (_) => demos.refreshToken()),
            ShowcaseAction('Sign out', (_) => demos.signOut()),
          ],
        ),
        ShowcaseEntry(
          title: 'Connectivity contract',
          summary:
              'ConnectivityProvider and ConnectivityState, with a fake '
              'provider.',
          actions: [ShowcaseAction('Toggle', (_) => demos.toggleConnection())],
        ),
        ShowcaseEntry(
          title: 'Validation contract',
          summary:
              'A ValidationRule returns a ValidationResult: Valid, or Invalid '
              'with messages.',
          inputLabel: 'Email',
          actions: [ShowcaseAction('Validate', demos.validate)],
        ),
        ShowcaseEntry(
          title: 'Test fixtures',
          summary:
              'Fixtures and FixtureProvider: ready-made test values. The fakes '
              'above are the testing library\'s mocks and spies.',
          actions: [ShowcaseAction('Show', (_) => demos.fixtures())],
        ),
      ],
    );
  }
}

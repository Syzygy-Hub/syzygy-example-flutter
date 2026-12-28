import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../navigation/app_router.dart';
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
    return Scaffold(
      appBar: SyzygyAppBar(
        title: 'Foundation',
        leading: AppBackButton(onPressed: () => context.go(AppRoutes.home)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShowcaseEntry(
                title: 'LoadState',
                summary: 'Screen state that keeps the last value on refresh.',
                actions: [
                  ShowcaseAction('Start loading', (_) => demos.startLoading()),
                  ShowcaseAction('Succeed', (_) => demos.succeed()),
                  ShowcaseAction('Succeed empty', (_) => demos.succeedEmpty()),
                  ShowcaseAction('Fail', (_) => demos.fail()),
                  ShowcaseAction('Map to count', (_) => demos.mapToCount()),
                ],
              ),
              ShowcaseEntry(
                title: 'appendPage',
                summary: 'Joins the next page and ignores repeated ones.',
                actions: [
                  ShowcaseAction('Next page', (_) => demos.appendNext()),
                  ShowcaseAction('Repeat page', (_) => demos.appendRepeat()),
                  ShowcaseAction('Skip ahead', (_) => demos.appendSkip()),
                  ShowcaseAction('Page 1 again', (_) => demos.refreshPages()),
                ],
              ),
              ShowcaseEntry(
                title: 'isRetryable',
                summary: 'Says from the error code whether to try again.',
                actions: [
                  ShowcaseAction('Check codes', (_) => demos.checkRetryable()),
                ],
              ),
              ShowcaseEntry(
                title: 'DateFormatting',
                summary:
                    'Four date styles, from a small formatter in this showcase.',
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
                title: 'SyzygyError',
                summary: 'Code, message and severity, here a storage error.',
                actions: [
                  ShowcaseAction('Show error', (_) => demos.storageError()),
                ],
              ),
              ShowcaseEntry(
                title: 'SyzygyFoundationError',
                summary: 'Six error types a switch must cover.',
                actions: [
                  ShowcaseAction('Next error', (_) => demos.foundationError()),
                ],
              ),
              ShowcaseEntry(
                title: 'SyzygyID',
                summary: 'Typed random identifiers.',
                actions: [
                  ShowcaseAction('Generate', (_) => demos.generateId()),
                ],
              ),
              ShowcaseEntry(
                title: 'SyzygyPage and PaginationRequest',
                summary: 'Asks a fake list of 7 items for a page of 3.',
                inputLabel: 'Page number (1 to 3)',
                actions: [ShowcaseAction('Request', demos.requestPage)],
              ),
              ShowcaseEntry(
                title: 'Time',
                summary: 'Timestamps, durations and time providers.',
                actions: [
                  ShowcaseAction('Time open', (_) => demos.elapsed()),
                  ShowcaseAction('Fixed clock', (_) => demos.fixedTime()),
                  ShowcaseAction('Duration', (_) => demos.duration()),
                ],
              ),
              ShowcaseEntry(
                title: 'Validation',
                summary: 'A ValidationRule returns valid or the messages.',
                inputLabel: 'Email',
                actions: [ShowcaseAction('Validate', demos.validate)],
              ),
              ShowcaseEntry(
                title: 'Network',
                summary: 'Request and response types with a fake client.',
                actions: [
                  ShowcaseAction('Get (200)', (_) => demos.send(status: 200)),
                  ShowcaseAction('Get (500)', (_) => demos.send(status: 500)),
                ],
              ),
              ShowcaseEntry(
                title: 'Storage',
                summary: 'Typed keys and codecs over fake in-memory storage.',
                actions: [
                  ShowcaseAction('Save', (_) => demos.saveCount()),
                  ShowcaseAction('Remove', (_) => demos.removeCount()),
                  ShowcaseAction('Read damaged', (_) => demos.readDamaged()),
                ],
              ),
              ShowcaseEntry(
                title: 'Auth',
                summary: 'Tokens and auth states with a fake provider.',
                actions: [
                  ShowcaseAction('Sign in', (_) => demos.signIn()),
                  ShowcaseAction('Refresh', (_) => demos.refreshToken()),
                  ShowcaseAction('Sign out', (_) => demos.signOut()),
                ],
              ),
              ShowcaseEntry(
                title: 'Analytics',
                summary: 'Typed events and traits, recorded by a spy.',
                actions: [
                  ShowcaseAction('Track', (_) => demos.track()),
                  ShowcaseAction('Identify', (_) => demos.identify()),
                  ShowcaseAction('Reset', (_) => demos.resetAnalytics()),
                ],
              ),
              ShowcaseEntry(
                title: 'Logging',
                summary: 'Levels and entries, kept by a fake logger.',
                actions: [
                  for (final level in LogLevel.values)
                    ShowcaseAction(level.name, (_) => demos.log(level)),
                ],
              ),
              ShowcaseEntry(
                title: 'Connectivity',
                summary: 'Online state from a fake provider.',
                actions: [
                  ShowcaseAction('Toggle', (_) => demos.toggleConnection()),
                ],
              ),
              ShowcaseEntry(
                title: 'WebSocket',
                summary: 'A fake socket that echoes what you send.',
                inputLabel: 'Message',
                actions: [
                  ShowcaseAction('Connect', (_) => demos.connectSocket()),
                  ShowcaseAction('Send', demos.sendSocket),
                  ShowcaseAction('Disconnect', (_) => demos.disconnectSocket()),
                ],
              ),
              ShowcaseEntry(
                title: 'SyzygyEnvironment',
                summary: 'Debug, staging or production.',
                actions: [
                  ShowcaseAction('Next', (_) => demos.nextEnvironment()),
                ],
              ),
              ShowcaseEntry(
                title: 'Configuration and build info',
                summary: 'What an app tells the libraries about itself.',
                actions: [ShowcaseAction('Show', (_) => demos.configuration())],
              ),
              ShowcaseEntry(
                title: 'SyzygyVersion',
                summary: 'The library version, with comparison.',
                actions: [ShowcaseAction('Show', (_) => demos.version())],
              ),
              ShowcaseEntry(
                title: 'Fixtures',
                summary:
                    'Ready-made test values. The fakes above are the testing '
                    'library\'s mocks.',
                actions: [ShowcaseAction('Show', (_) => demos.fixtures())],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';

import '../showcase_entry.dart';
import 'core_demos.dart';

/// One entry per public Core feature.
class CoreShowcaseScreen extends StatefulWidget {
  const CoreShowcaseScreen({super.key});

  @override
  State<CoreShowcaseScreen> createState() => _CoreShowcaseScreenState();
}

class _CoreShowcaseScreenState extends State<CoreShowcaseScreen> {
  final _demos = CoreDemos();

  @override
  void dispose() {
    _demos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final demos = _demos;
    return ShowcasePage(
      title: 'Core',
      entries: [
        ShowcaseEntry(
          title: 'Errors',
          summary:
              'What Core throws is a CoreStateError, which is also a SyzygyError '
              'with a code.',
          actions: [ShowcaseAction('Cause errors', (_) => demos.showErrors())],
        ),
        ShowcaseEntry(
          title: 'Configuration',
          summary:
              'ConfigRegistry: a typed ConfigKey with a value per environment.',
          inputLabel: 'Global api_url',
          actions: [
            ShowcaseAction('Set global', demos.setGlobal),
            ShowcaseAction('Next environment', (_) => demos.nextEnvironment()),
          ],
        ),
        ShowcaseEntry(
          title: 'Dependency injection',
          summary:
              'SyzygyContainer: which instance it and its child get, by Lifetime.',
          actions: [
            for (final lifetime in Lifetime.values)
              ShowcaseAction(lifetime.name, (_) => demos.resolve(lifetime)),
            ShowcaseAction('Reset', (_) => demos.resetRegistrations()),
          ],
        ),
        ShowcaseEntry(
          title: 'Event bus',
          summary:
              'EventBus: publish to a subscriber, or cancel its '
              'SubscriptionToken.',
          inputLabel: 'Event',
          actions: [
            ShowcaseAction('Publish', demos.publish),
            ShowcaseAction(
              'Cancel or resubscribe',
              (_) => demos.toggleSubscription(),
            ),
          ],
        ),
        ShowcaseEntry(
          title: 'Feature flags',
          summary:
              'FeatureFlag in an InMemoryFeatureFlagProvider: default, value and '
              'override.',
          actions: [
            ShowcaseAction('Read', (_) => demos.readFlag()),
            ShowcaseAction('Value on', (_) => demos.setFlag(true)),
            ShowcaseAction('Value off', (_) => demos.setFlag(false)),
            ShowcaseAction('Override on', (_) => demos.overrideFlag()),
            ShowcaseAction('Clear override', (_) => demos.clearFlagOverride()),
          ],
        ),
        ShowcaseEntry(
          title: 'Lifecycle',
          summary:
              'An AppLifecycleTracker and AppLifecycleObserver, moved by hand, not '
              'by the real app.',
          actions: [
            for (final state in SyzygyAppLifecycleState.values)
              ShowcaseAction(state.name, (_) => demos.transition(state)),
          ],
        ),
        ShowcaseEntry(
          title: 'Logging',
          summary:
              'Logger with a LogDestination that keeps info and above, and a fixed '
              'clock. ConsoleLogDestination prints.',
          actions: [
            for (final level in LogLevel.values)
              ShowcaseAction(level.name, (_) => demos.log(level)),
            ShowcaseAction('Console', (_) => demos.printToConsole()),
          ],
        ),
        ShowcaseEntry(
          title: 'Navigation and deep links',
          summary:
              'SyzygyRouter with a route stack of its own, a RouteGuard and a '
              'DeepLinkParser.',
          inputLabel: 'Deep link',
          actions: [
            ShowcaseAction('Open link', demos.openLink),
            ShowcaseAction('Push members', (_) => demos.push('/members')),
            ShowcaseAction('Toggle sign-in', (_) => demos.toggleSignIn()),
            ShowcaseAction('Replace', (_) => demos.replace()),
            ShowcaseAction('Pop', (_) => demos.pop()),
            ShowcaseAction('Pop to root', (_) => demos.popToRoot()),
          ],
        ),
        ShowcaseEntry(
          title: 'Scheduling',
          summary:
              'Debouncer, Throttler and DefaultScheduler, which gives a '
              'CancellableTask. The last one runs on a fake clock.',
          actions: [
            ShowcaseAction('Debounce', (_) => demos.debounce()),
            ShowcaseAction('Throttle', (_) => demos.throttle()),
            ShowcaseAction(
              'Schedule and cancel',
              (_) => demos.scheduleAndCancel(),
            ),
            ShowcaseAction('Fake clock', (_) => demos.fixedClock()),
          ],
        ),
        ShowcaseEntry(
          title: 'State',
          summary:
              'StateStore with a StateReducer and a selection that skips repeats.',
          actions: [
            ShowcaseAction('Add 1', (_) => demos.dispatch(1)),
            ShowcaseAction('Add 2', (_) => demos.dispatch(2)),
          ],
        ),
        ShowcaseEntry(
          title: 'Validation',
          summary:
              'RequiredValidator, MinLengthValidator, MaxLengthValidator, '
              'EmailValidator, RegexValidator and a ValidationPipeline on the '
              'same text.',
          inputLabel: 'Text to check',
          actions: [ShowcaseAction('Validate', demos.validate)],
        ),
        ShowcaseEntry(
          title: 'Version',
          summary: 'SyzygyCore.version: the version of this library.',
          actions: [ShowcaseAction('Show', (_) => demos.version())],
        ),
      ],
    );
  }
}

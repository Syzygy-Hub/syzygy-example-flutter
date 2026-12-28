import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../navigation/app_router.dart';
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
    return Scaffold(
      appBar: SyzygyAppBar(
        title: 'Core',
        leading: AppBackButton(onPressed: () => context.go(AppRoutes.home)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShowcaseEntry(
                title: 'Errors',
                summary: 'What Core throws is also a SyzygyError with a code.',
                actions: [
                  ShowcaseAction('Cause errors', (_) => demos.showErrors()),
                ],
              ),
              ShowcaseEntry(
                title: 'Configuration',
                summary: 'Typed keys with a value per environment.',
                inputLabel: 'Global api_url',
                actions: [
                  ShowcaseAction('Set global', demos.setGlobal),
                  ShowcaseAction(
                    'Next environment',
                    (_) => demos.nextEnvironment(),
                  ),
                ],
              ),
              ShowcaseEntry(
                title: 'Dependency injection',
                summary:
                    'Which instance a container and its child get, by lifetime.',
                actions: [
                  for (final lifetime in Lifetime.values)
                    ShowcaseAction(
                      lifetime.name,
                      (_) => demos.resolve(lifetime),
                    ),
                  ShowcaseAction('Reset', (_) => demos.resetRegistrations()),
                ],
              ),
              ShowcaseEntry(
                title: 'Event bus',
                summary: 'Publish to a subscriber, or cancel it.',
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
                summary: 'Default, value and override, held in memory.',
                actions: [
                  ShowcaseAction('Read', (_) => demos.readFlag()),
                  ShowcaseAction('Value on', (_) => demos.setFlag(true)),
                  ShowcaseAction('Value off', (_) => demos.setFlag(false)),
                  ShowcaseAction('Override on', (_) => demos.overrideFlag()),
                  ShowcaseAction(
                    'Clear override',
                    (_) => demos.clearFlagOverride(),
                  ),
                ],
              ),
              ShowcaseEntry(
                title: 'Lifecycle',
                summary: 'A tracker moved by hand, not by the real app.',
                actions: [
                  for (final state in SyzygyAppLifecycleState.values)
                    ShowcaseAction(state.name, (_) => demos.transition(state)),
                ],
              ),
              ShowcaseEntry(
                title: 'Logging',
                summary: 'Level filtering, with a fixed fake clock.',
                actions: [
                  for (final level in LogLevel.values)
                    ShowcaseAction(level.name, (_) => demos.log(level)),
                ],
              ),
              ShowcaseEntry(
                title: 'Navigation and deep links',
                summary:
                    'A route stack of its own, a sign-in guard and a parser.',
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
                summary: 'Debounce, throttle, cancel and a fake clock.',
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
                summary: 'A store with a reducer and a distinct selection.',
                actions: [
                  ShowcaseAction('Add 1', (_) => demos.dispatch(1)),
                  ShowcaseAction('Add 2', (_) => demos.dispatch(2)),
                ],
              ),
              ShowcaseEntry(
                title: 'Validation',
                summary: 'Every Core validator on the same text.',
                inputLabel: 'Text to check',
                actions: [ShowcaseAction('Validate', demos.validate)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

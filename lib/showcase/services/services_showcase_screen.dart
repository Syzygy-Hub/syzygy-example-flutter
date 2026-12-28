import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart'
    show ConnectivityState;
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../navigation/app_router.dart';
import '../showcase_entry.dart';
import 'services_demos.dart';

/// One entry per Services area, plus redaction and online/offline.
class ServicesShowcaseScreen extends StatefulWidget {
  const ServicesShowcaseScreen({super.key});

  @override
  State<ServicesShowcaseScreen> createState() => _ServicesShowcaseScreenState();
}

class _ServicesShowcaseScreenState extends State<ServicesShowcaseScreen> {
  final _demos = ServicesDemos();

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
        title: 'Services',
        leading: AppBackButton(onPressed: () => context.go(AppRoutes.home)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShowcaseEntry(
                title: 'Networking',
                summary: 'Retries and typed errors, from a fake server.',
                actions: [
                  ShowcaseAction('GET', (_) => demos.get('items')),
                  ShowcaseAction(
                    'Fail twice',
                    (_) => demos.get('items', failures: 2),
                  ),
                  ShowcaseAction('Not found', (_) => demos.get('missing')),
                ],
              ),
              ShowcaseEntry(
                title: 'Persistence',
                summary: 'Secure storage over a fake in-memory store.',
                inputLabel: 'Note',
                actions: [
                  ShowcaseAction('Save', demos.save),
                  ShowcaseAction('Read', (_) => demos.read()),
                  ShowcaseAction('Clear', (_) => demos.clear()),
                ],
              ),
              ShowcaseEntry(
                title: 'Auth',
                summary:
                    'Sample tokens and fake biometrics. Biometrics are only a '
                    'yes/no check in the app: the server must verify anything '
                    'sensitive.',
                actions: [
                  ShowcaseAction('Sign in expired', (_) => demos.signIn()),
                  ShowcaseAction('Call API', (_) => demos.callApi()),
                  ShowcaseAction('Refresh', (_) => demos.refresh()),
                  ShowcaseAction(
                    'Rejected refresh',
                    (_) => demos.refresh(reject: true),
                  ),
                  ShowcaseAction('Sign out', (_) => demos.signOut()),
                  ShowcaseAction('Biometric check', (_) => demos.biometric()),
                ],
              ),
              ShowcaseEntry(
                title: 'File management',
                summary: 'A real file in a temporary folder.',
                inputLabel: 'File text',
                actions: [
                  ShowcaseAction('Write', demos.writeFile),
                  ShowcaseAction('Read file', (_) => demos.readFile()),
                  ShowcaseAction('Delete', (_) => demos.deleteFile()),
                ],
              ),
              ShowcaseEntry(
                title: 'Push notifications',
                summary: 'A fake push service; nothing is delivered.',
                actions: [
                  ShowcaseAction('Allow', (_) => demos.allowPush()),
                  ShowcaseAction('Receive', (_) => demos.receivePush()),
                  ShowcaseAction('Tap', (_) => demos.tapPush()),
                  ShowcaseAction('Unregister', (_) => demos.unregisterPush()),
                ],
              ),
              ShowcaseEntry(
                title: 'Device',
                summary: 'This device; the ID is kept in memory only.',
                actions: [ShowcaseAction('Show', (_) => demos.deviceInfo())],
              ),
              ShowcaseEntry(
                title: 'Remote config',
                summary: 'Cached for an hour, with a fake server and clock.',
                actions: [
                  ShowcaseAction('Read value', (_) => demos.readConfig()),
                  ShowcaseAction('Fetch', (_) => demos.fetchConfig()),
                  ShowcaseAction('Change server', (_) => demos.changeServer()),
                  ShowcaseAction('Add an hour', (_) => demos.advanceHour()),
                ],
              ),
              ShowcaseEntry(
                title: 'Analytics',
                summary: 'Events held in memory; nothing is sent.',
                actions: [
                  ShowcaseAction('Track screen', (_) => demos.trackScreen()),
                  ShowcaseAction('New session', (_) => demos.resetAnalytics()),
                ],
              ),
              ShowcaseEntry(
                title: 'Crash reporting',
                summary: 'Reports held in memory; nothing is sent.',
                inputLabel: 'Breadcrumb',
                actions: [
                  ShowcaseAction('Leave', demos.breadcrumb),
                  ShowcaseAction('Record error', (_) => demos.recordError()),
                  ShowcaseAction(
                    'Clear breadcrumbs',
                    (_) => demos.clearBreadcrumbs(),
                  ),
                ],
              ),
              ShowcaseEntry(
                title: 'WebSocket',
                summary: 'A fake socket that echoes what is sent.',
                inputLabel: 'Message',
                actions: [
                  ShowcaseAction('Connect', (_) => demos.connect()),
                  ShowcaseAction('Send', demos.sendSocket),
                  ShowcaseAction('Disconnect', (_) => demos.disconnect()),
                ],
              ),
              ShowcaseEntry(
                title: 'Redaction',
                summary:
                    'What is logged for a request. Empty uses a URL full of '
                    'sample secrets.',
                inputLabel: 'URL',
                actions: [ShowcaseAction('Log request', demos.logRequest)],
              ),
              ShowcaseEntry(
                title: 'Online/offline',
                summary:
                    'The switch reports to the detector, in place of a real '
                    'one. Polling and the URL check ask a fake server.',
                control: StreamBuilder<ConnectivityState>(
                  stream: demos.reported.stateStream,
                  initialData: demos.reported.state,
                  builder: (context, snapshot) => Row(
                    children: [
                      Expanded(child: Text('Detector: ${snapshot.data!.name}')),
                      const Text('Pretend offline'),
                      Switch(
                        value: snapshot.data == ConnectivityState.disconnected,
                        onChanged: demos.pretendOffline,
                      ),
                    ],
                  ),
                ),
                actions: [
                  ShowcaseAction('Poll now', (_) => demos.pollNow()),
                  ShowcaseAction('Check URL', (_) => demos.checkUrl()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

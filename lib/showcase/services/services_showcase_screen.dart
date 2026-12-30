import 'package:flutter/material.dart';

import '../connectivity_picker.dart';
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
    return ShowcasePage(
      title: 'Services',
      entries: [
        ShowcaseEntry(
          title: 'Networking',
          summary:
              'HttpNetworkClient: retries with a BackoffClock, HttpNetworkError '
              'and a RequestInterceptor. The servers are inside the app.',
          actions: [
            ShowcaseAction('GET', (_) => demos.get('items')),
            ShowcaseAction(
              'Fail twice',
              (_) => demos.get('items', failures: 2),
            ),
            ShowcaseAction('Not found', (_) => demos.get('missing')),
            ShowcaseAction('Backoff', (_) => demos.backoff()),
            ShowcaseAction('Real request', (_) => demos.realRequest()),
          ],
        ),
        ShowcaseEntry(
          title: 'Authentication',
          summary:
              'TokenAuthProvider, TokenRefreshConfig, AuthenticatedNetworkClient '
              'and BiometricAuthenticator, with sample tokens and a fake '
              'prompt. Biometrics are only a yes/no check in the app: the '
              'server must verify anything sensitive.',
          actions: [
            ShowcaseAction('Sign in expired', (_) => demos.signIn()),
            ShowcaseAction('Call API', (_) => demos.callApi()),
            ShowcaseAction('Refresh', (_) => demos.refresh()),
            ShowcaseAction(
              'Rejected refresh',
              (_) => demos.refresh(reject: true),
            ),
            ShowcaseAction('Sign out', (_) => demos.signOut()),
            ShowcaseAction('Check a JWT', (_) => demos.checkJwt()),
            ShowcaseAction('Biometric check', (_) => demos.biometric()),
          ],
        ),
        ShowcaseEntry(
          title: 'Storage',
          summary:
              'SecureStorageProvider over a SecureStoreAdapter, here a fake '
              'one in memory.',
          inputLabel: 'Note',
          actions: [
            ShowcaseAction('Save', demos.save),
            ShowcaseAction('Read', (_) => demos.read()),
            ShowcaseAction('Clear', (_) => demos.clear()),
          ],
        ),
        ShowcaseEntry(
          title: 'Files',
          summary: 'IoFileProvider: a real file in a temporary folder.',
          inputLabel: 'File text',
          actions: [
            ShowcaseAction('Write', demos.writeFile),
            ShowcaseAction('Read file', (_) => demos.readFile()),
            ShowcaseAction('Delete', (_) => demos.deleteFile()),
          ],
        ),
        ShowcaseEntry(
          title: 'Remote config',
          summary:
              'NetworkRemoteConfigProvider, cached for an hour, with a fake '
              'server and clock. InMemoryRemoteConfigProvider is for tests.',
          actions: [
            ShowcaseAction('Read value', (_) => demos.readConfig()),
            ShowcaseAction('Fetch', (_) => demos.fetchConfig()),
            ShowcaseAction('Change server', (_) => demos.changeServer()),
            ShowcaseAction('Add an hour', (_) => demos.advanceHour()),
            ShowcaseAction('In memory', (_) => demos.inMemoryConfig()),
          ],
        ),
        ShowcaseEntry(
          title: 'WebSocket',
          summary:
              'InMemoryWebSocketProvider echoes what is sent. '
              'DartWebSocketProvider does the same with a server inside the '
              'app.',
          inputLabel: 'Message',
          actions: [
            ShowcaseAction('Connect', (_) => demos.connect()),
            ShowcaseAction('Send', demos.sendSocket),
            ShowcaseAction('Disconnect', (_) => demos.disconnect()),
            ShowcaseAction('Real socket', (_) => demos.realSocket()),
          ],
        ),
        ShowcaseEntry(
          title: 'Push notifications',
          summary:
              'AdapterPushProvider with a PushPlatformAdapter that answers for '
              'the push service. Nothing is delivered.',
          actions: [
            ShowcaseAction('Allow', (_) => demos.allowPush()),
            ShowcaseAction('Receive', (_) => demos.receivePush()),
            ShowcaseAction('Tap', (_) => demos.tapPush()),
            ShowcaseAction('Unregister', (_) => demos.unregisterPush()),
            ShowcaseAction('Refuse', (_) => demos.refusePush()),
          ],
        ),
        ShowcaseEntry(
          title: 'Analytics',
          summary:
              'InMemoryAnalyticsProvider and ConsoleAnalyticsProvider; nothing '
              'is sent.',
          actions: [
            ShowcaseAction('Track screen', (_) => demos.trackScreen()),
            ShowcaseAction('New session', (_) => demos.resetAnalytics()),
            ShowcaseAction('Console', (_) => demos.printAnalytics()),
          ],
        ),
        ShowcaseEntry(
          title: 'Crash reporting',
          summary:
              'InMemoryCrashReporter with its Breadcrumbs, and what '
              'ConsoleCrashReporter prints. Nothing is sent.',
          inputLabel: 'Breadcrumb',
          actions: [
            ShowcaseAction('Leave', demos.breadcrumb),
            ShowcaseAction('Record error', (_) => demos.recordError()),
            ShowcaseAction(
              'Clear breadcrumbs',
              (_) => demos.clearBreadcrumbs(),
            ),
            ShowcaseAction('Console report', (_) => demos.printReport()),
          ],
        ),
        ShowcaseEntry(
          title: 'Device',
          summary: 'IoDeviceProvider: this device. The ID is in memory only.',
          actions: [ShowcaseAction('Show', (_) => demos.deviceInfo())],
        ),
        ShowcaseEntry(
          title: 'Redaction',
          summary:
              'What HttpNetworkClient logs for a request, and what a crash '
              'report keeps of an address with a space in its password. Empty '
              'uses a URL full of sample secrets.',
          inputLabel: 'URL',
          actions: [
            ShowcaseAction('Log request', demos.logRequest),
            ShowcaseAction(
              'Address with a space',
              (_) => demos.redactMessage(),
            ),
          ],
        ),
        ShowcaseEntry(
          title: 'Online and offline',
          summary:
              'ReportedConnectivityProvider, told by your choice in place of a '
              'real detector. PollingConnectivityProvider and '
              'urlConnectivityCheck ask a fake server.',
          control: (show) => ConnectivityPicker(
            provider: demos.reported,
            onChanged: (state) {
              demos.report(state);
              show('Detector: ${demos.reported.state.name}');
            },
          ),
          actions: [
            ShowcaseAction('Poll now', (_) => demos.pollNow()),
            ShowcaseAction('Check URL', (_) => demos.checkUrl()),
          ],
        ),
      ],
    );
  }
}

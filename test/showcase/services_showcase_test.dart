import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/showcase/services/services_demos.dart';
import 'package:syzygy_example/showcase/services/services_showcase_screen.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

import '../support/app_harness.dart';
import '../support/showcase_harness.dart';

void main() {
  testWidgets('opens from the home screen', (tester) async {
    await startDemoApp(tester, signedIn: true);
    await tapText(tester, 'Showcase');
    await tapText(tester, 'Services');
    expect(find.byType(ServicesShowcaseScreen), findsOneWidget);
  });

  testWidgets('every entry opens and every button gives a result', (
    tester,
  ) async {
    await pumpShowcase(tester, const ServicesShowcaseScreen());
    await expectEveryEntryWorks(tester, const [
      'Networking',
      'Authentication',
      'Storage',
      'Files',
      'Remote config',
      'WebSocket',
      'Push notifications',
      'Analytics',
      'Crash reporting',
      'Device',
      'Redaction',
      'Online and offline',
    ]);
  });

  testWidgets('every entry fits a small phone with large text', (tester) async {
    await expectEveryEntryFits(tester, const ServicesShowcaseScreen());
  });

  testWidgets('the chosen state reaches the detector', (tester) async {
    await pumpShowcase(tester, const ServicesShowcaseScreen());
    for (final state in ['disconnected', 'unknown', 'connected']) {
      expect(
        await tapIn(tester, 'Online and offline', find.text(state)),
        'Detector: $state',
      );
    }
  });

  test('demos show what Services does', () async {
    final overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = overrides);
    final demos = ServicesDemos();
    addTearDown(demos.dispose);

    expect(await demos.get('items', failures: 2), 'HTTP 200 after 2 retries');
    expect(await demos.get('missing'), 'HTTP 404: not_found');

    await demos.signIn();
    expect(await demos.refresh(), endsWith('stored: sample-2'));
    expect(
      await demos.refresh(reject: true),
      endsWith('Unauthenticated, stored: none'),
    );

    expect(await demos.writeFile('abc'), 'File: abc');
    expect(await demos.deleteFile(), 'No file');

    expect(await demos.fetchConfig(), 'limit: 20');
    demos.changeServer();
    expect(await demos.fetchConfig(), 'limit: 20');
    demos.advanceHour();
    expect(await demos.fetchConfig(), 'limit: 30');

    final logged = await demos.logRequest('');
    for (final secret in ['sam:pw', '123456', 'abc', 'frag', 'Bearer sample']) {
      expect(logged, isNot(contains(secret)));
    }
    expect(logged, contains('q=shoes'));

    // An address with a space in its password.
    expect(
      demos.redactMessage(),
      'https://api.invalid/login?password=<redacted>&page=2',
    );

    expect(
      await demos.realRequest(),
      'The server got: added by an interceptor',
    );
    expect(await demos.realSocket(), 'Echo: over a real socket');
    expect(demos.checkJwt(), 'Expired: true');
    expect(demos.printReport(), contains('password: <redacted>'));
    expect(demos.printAnalytics(), contains('event=screen_view'));

    expect(await demos.pollNow(), 'Polling detector: connected');
    demos.report(ConnectivityState.disconnected);
    expect(await demos.pollNow(), 'Polling detector: disconnected');
    expect(await demos.checkUrl(), 'URL check: false');
  });
}

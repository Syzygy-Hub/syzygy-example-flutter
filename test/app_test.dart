import 'dart:io';

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';
import 'package:syzygy_example/core/api_client.dart';
import 'package:syzygy_example/core/constants/app_constants.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/auth/data/auth_session.dart';
import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import 'support/app_harness.dart';
import 'support/fake_server.dart';

final _signInButton = find.widgetWithText(PrimaryButton, 'Sign in');

void main() {
  testWidgets('sign in with the demo account, then sign out', (tester) async {
    await startDemoApp(tester);
    expect(_signInButton, findsOneWidget);

    await tapText(tester, 'Use the demo account');
    await tester.enterText(find.byType(TextFormField).last, 'wrong');
    await tester.tap(_signInButton);
    await tester.pumpAndSettle();
    final error = find.text('Wrong email or password.');
    // The keyboard is closed, so nothing covers the message.
    expect(tester.testTextInput.isVisible, isFalse);
    // Under the fields.
    expect(
      tester.getTopLeft(error).dy,
      greaterThan(tester.getBottomLeft(find.byType(TextFormField).last).dy),
    );

    await tapText(tester, 'Use the demo account');
    await tester.tap(_signInButton);
    await tester.pumpAndSettle();
    expect(find.text('Hello, Demo User'), findsOneWidget);

    await tapText(tester, 'Settings');
    await tapText(tester, 'Sign out');
    expect(_signInButton, findsOneWidget);
  });

  testWidgets('settings can be opened signed out', (tester) async {
    await startDemoApp(tester);
    await tapText(tester, 'Settings');
    expect(find.text(AppConstants.version), findsOneWidget);
    expect(find.text('Debug'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(_signInButton, findsOneWidget);
  });

  testWidgets('a failing /me shows a notice and the rows still work', (
    tester,
  ) async {
    final server = FakeServer()..failPaths['/me'] = 501;
    await startRealApp(tester, server);
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text(ApiError.server.message), findsOneWidget);

    await tapText(tester, 'Activity');
    expect(find.text('Real 1'), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();

    server.failPaths.clear();
    await tapText(tester, 'Retry');
    expect(find.text('Hello, Sam'), findsOneWidget);
    expect(find.text(ApiError.server.message), findsNothing);
  });

  testWidgets('a rejected session returns to Sign in from any screen', (
    tester,
  ) async {
    final server = FakeServer();
    await startRealApp(tester, server);
    await tapText(tester, 'Settings');
    server.refreshStatus = 401;
    await appContainer.resolve<TokenAuthProvider>().refreshToken();
    await tester.pumpAndSettle();

    expect(appContainer.resolve<AuthSession>().isSignedIn, isFalse);
    expect(_signInButton, findsOneWidget);
  });

  testWidgets('another user sees nothing of the last one', (tester) async {
    final server = FakeServer();
    await startRealApp(tester, server);
    expect(find.text('Hello, Sam'), findsOneWidget);
    await tapText(tester, 'Settings');
    server.offline = true;
    await tapText(tester, 'Sign out');
    expect(_signInButton, findsOneWidget);

    server
      ..offline = false
      ..user = {'name': 'Kim', 'email': 'kim@example.com'};
    await tester.enterText(
      find.byType(TextFormField).first,
      'user@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'secret');
    await tester.tap(_signInButton);
    await tester.pumpAndSettle();
    expect(find.text('Hello, Kim'), findsOneWidget);
  });

  testWidgets('Appearance applies at once and is kept', (tester) async {
    final settings = preferences();
    await startDemoApp(tester, settings: settings);
    await tapText(tester, 'Settings');
    SyzygyTheme theme() =>
        SyzygyThemeProvider.of(tester.element(find.byType(SyzygyAppBar).last));
    expect(theme(), SyzygyTheme.defaultTheme);

    await tapText(tester, 'Dark');
    expect(theme(), SyzygyTheme.dark);
    expect(settings.storage['appearance'], 'dark');

    await tester.pumpWidget(const SizedBox());
    await resetDI();
    await startDemoApp(tester, settings: settings);
    expect(
      SyzygyThemeProvider.of(tester.element(_signInButton)),
      SyzygyTheme.dark,
    );
  });

  testWidgets('Appearance can be chosen with large text too', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final settings = preferences();
    await startDemoApp(tester, settings: settings);
    await tapText(tester, 'Settings');
    expect(find.byType(SegmentedControl<ThemeMode>), findsNothing);
    await tapText(tester, 'Dark');
    expect(settings.storage['appearance'], 'dark');
  });

  testWidgets('follows the system dark setting', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await startDemoApp(tester);

    expect(
      SyzygyThemeProvider.of(tester.element(_signInButton)),
      SyzygyTheme.dark,
    );
  });

  testWidgets('forwards the app lifecycle to Core', (tester) async {
    await startDemoApp(tester);
    final tracker = appContainer.resolve<AppLifecycleTracker>();

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(tracker.currentState, SyzygyAppLifecycleState.background);

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(tracker.currentState, SyzygyAppLifecycleState.active);
  });

  testWidgets('every screen fits a small phone with large text', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await startDemoApp(tester);
    await tapText(tester, 'Use the demo account');
    await tester.ensureVisible(_signInButton);
    await tester.pumpAndSettle();
    await tester.tap(_signInButton);
    await tester.pumpAndSettle();
    for (final screen in ['Activity', 'Showcase', 'Settings']) {
      await tapText(tester, screen);
      expect(tester.takeException(), isNull, reason: screen);
      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();
    }
  });

  test('the shown version is the one in pubspec.yaml', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('\nversion: ${AppConstants.version}+'),
    );
  });
}

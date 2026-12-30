import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/showcase/ui/ui_demos.dart';
import 'package:syzygy_example/showcase/ui/ui_showcase_screen.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../support/app_harness.dart';
import '../support/showcase_harness.dart';

void main() {
  testWidgets('opens from the home screen', (tester) async {
    await startDemoApp(tester, signedIn: true);
    await tapText(tester, 'Showcase');
    // Its loading view never settles.
    await tester.tap(find.text('UI'));
    await settle(tester);
    expect(find.byType(UiShowcaseScreen), findsOneWidget);
  });

  testWidgets('every entry opens and every button gives a result', (
    tester,
  ) async {
    await pumpShowcase(tester, const UiShowcaseScreen());
    await expectEveryEntryWorks(
      tester,
      const [
        'Screen state',
        'Error view',
        'Forms',
        'Dates',
        'Images',
        'Phone numbers',
        'Paged list',
        'Offline banner',
        'Logging and tracking',
        'Buttons',
        'Inputs',
        'Feedback',
        'Display',
        'Navigation',
        'Overlays',
        'Layout',
        'Theme and tokens',
      ],
      firstControls: {
        'Offline banner': find.text('disconnected'),
        'Buttons': find.text('Primary'),
        'Inputs': find.byType(Switch),
        'Feedback': find.text('More progress'),
        'Display': find.byIcon(Icons.star_border),
        'Navigation': find.text('Next step'),
        'Overlays': find.text('Confirm dialog'),
        'Layout': find.text('Add a box'),
        'Theme and tokens': find.text('Dark'),
      },
    );
  });

  testWidgets('every entry fits a small phone with large text', (tester) async {
    await expectEveryEntryFits(tester, const UiShowcaseScreen());
  });

  Finder button(String label) => find.widgetWithText(SecondaryButton, label);

  testWidgets('forms, banner and tracking work on screen', (tester) async {
    await pumpShowcase(tester, const UiShowcaseScreen());

    expect(
      await tapIn(tester, 'Forms', button('Submit')),
      'Enter a name, Use at least 3 characters',
    );
    expect(find.text('Enter a name'), findsOneWidget);
    await tapIn(tester, 'Forms', button('Reset form'));
    expect(find.text('Enter a name'), findsNothing);

    const banner = 'Offline banner';
    await tapIn(tester, banner, find.text('disconnected'));
    expect(find.text('No internet connection'), findsOneWidget);
    for (final state in ['unknown', 'connected']) {
      expect(await tapIn(tester, banner, find.text(state)), 'Detector: $state');
      expect(find.text('No internet connection'), findsNothing);
    }

    const tracking = 'Logging and tracking';
    await tapIn(tester, tracking, find.text('Named'));
    await tapIn(tester, tracking, find.text('Unnamed'));
    expect(
      await tapIn(tester, tracking, button('Show recorded')),
      'Logged 1, tracked 1: {button: showcase_save}',
    );
  });

  testWidgets('a result does not leave room for the system bar inside', (
    tester,
  ) async {
    await pumpShowcase(tester, const UiShowcaseScreen());
    tester.view.padding = const FakeViewPadding(bottom: 40);
    await openEntry(tester, 'Offline banner');
    final banner = find.byType(NetworkStatusBanner).last;
    final before = tester.getSize(banner);

    await tapIn(tester, 'Offline banner', find.text('unknown'));
    expect(shownResult(tester), isNotNull);
    expect(tester.getSize(banner), before);
  });

  testWidgets('a result reaches both sides, its text clears the cutout', (
    tester,
  ) async {
    await pumpShowcase(
      tester,
      const UiShowcaseScreen(),
      size: const Size(780, 360),
    );
    tester.view.padding = const FakeViewPadding(left: 50);
    await tapIn(tester, 'Offline banner', find.text('unknown'));

    final text = find.byKey(const ValueKey('showcase-result'));
    final bar = find.ancestor(of: text, matching: find.byType(Container)).first;
    expect(tester.getRect(bar).left, 0);
    expect(tester.getRect(bar).right, 780);
    expect(tester.getRect(text).left, greaterThanOrEqualTo(50));
  });

  testWidgets('dates follow the chosen locale', (tester) async {
    await pumpShowcase(tester, const UiShowcaseScreen());
    Future<String?> choose(String name) async {
      await tapIn(tester, 'Dates', find.byType(DropdownButton<String>));
      await tester.tap(find.text(name).last);
      await settle(tester);
      return shownResult(tester);
    }

    expect(await choose('UK English'), 'UK English: 5 Mar 2026');
    expect(await choose('Hindi'), startsWith('Hindi: 5 '));
    expect(
      await tapIn(tester, 'Dates', button('5 minutes later')),
      '5 मिनट पहले',
    );
  });

  testWidgets('images load from the in-app server within the limits', (
    tester,
  ) async {
    await pumpShowcase(tester, const UiShowcaseScreen());
    const images = 'Images';
    final failed = find.byIcon(Icons.broken_image_outlined);
    await tapIn(tester, images, button('Loaded'));
    expect(failed, findsNothing);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);

    for (final (label, reason) in [
      ('Failed', 'http_status'),
      ('Too large', 'too_large'),
      ('Bad redirect', 'redirect'),
      ('Refused', 'unsupported_address'),
    ]) {
      await tapIn(tester, images, button(label));
      expect(failed, findsOneWidget, reason: label);
      expect(
        await tapIn(tester, images, button('Show warning')),
        contains('reason: $reason'),
        reason: label,
      );
    }
  });

  testWidgets('the gallery controls answer', (tester) async {
    await pumpShowcase(tester, const UiShowcaseScreen());
    for (final (entry, target, result) in [
      ('Error view', button('Can be retried'), 'timeout, retryable: true'),
      ('Error view', find.text('Retry'), 'Tried again, and it worked'),
      ('Buttons', find.text('Destructive'), 'Tapped Destructive'),
      ('Buttons', find.byTooltip('Favourite'), 'Tapped Icon'),
      ('Inputs', find.text('Large'), 'RadioButtonInput: Large'),
      (
        'Inputs',
        find.text('Parse "1234,567"'),
        '"1234,567" in German euros: 1.234,56',
      ),
      ('Inputs', find.text('Paste "12-34 56"'), 'OTPInput: 123456'),
      ('Feedback', find.text('Add one'), 'EmptyStateView: add'),
      ('Feedback', find.text('Try once more'), 'ErrorStateView: retry'),
      ('Feedback', find.text('Snackbar'), 'Snackbar shown'),
      ('Display', find.text('CardView: tap me'), 'CardView: tapped'),
      ('Navigation', find.text('Shop'), 'Breadcrumbs: Shop'),
      ('Navigation', find.text('Open the side menu'), 'SideMenu: open'),
      ('Navigation', find.text('Choose this'), 'SideMenu: chosen'),
      ('Theme and tokens', find.text('High contrast'), 'Theme: contrast'),
    ]) {
      expect(await tapIn(tester, entry, target), result, reason: '$target');
      expect(tester.takeException(), isNull, reason: '$target');
    }
  });

  testWidgets('a snackbar does not follow to other screens', (tester) async {
    await pumpShowcase(tester, const UiShowcaseScreen());
    await tapIn(tester, 'Feedback', find.text('Snackbar'));
    expect(find.text('AppSnackbar'), findsOneWidget);
    await closeEntry(tester);
    expect(find.text('AppSnackbar'), findsNothing);
  });

  testWidgets('dialogs, sheets and transitions open and close', (tester) async {
    await pumpShowcase(tester, const UiShowcaseScreen());
    for (final (opener, closer, result) in [
      ('Confirm dialog', 'Delete', 'ConfirmDialog: confirmed'),
      ('Confirm dialog', 'Cancel', 'ConfirmDialog: cancelled'),
      ('Dialog', 'Close', 'ModalDialog: closed'),
      ('Bottom sheet', 'Close', 'BottomSheet: closed'),
      ('Action sheet', 'Share', 'ActionSheet: share'),
    ]) {
      await tapIn(tester, 'Overlays', button(opener));
      await tester.tap(find.text(closer).last);
      await settle(tester);
      expect(shownResult(tester), result);
    }
    await tapIn(tester, 'Overlays', find.text('Tap me for a popover'));
    expect(find.text('Popover: a little more about this'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);

    for (final name in ['slide', 'slide up', 'cross-fade', 'modal', 'scale']) {
      await tapIn(tester, 'Navigation', find.text(name));
      expect(find.text('Go back to see it in reverse'), findsOneWidget);
      await tester.tap(find.byType(AppBackButton).last);
      await settle(tester);
      expect(shownResult(tester), 'Closed the $name page');
    }
  });

  test('the paged list loads, fails and retries', () async {
    final demos = UiDemos(pageDelay: Duration.zero);
    addTearDown(demos.dispose);

    await demos.loadNext();
    expect(demos.items.value.value!.items, hasLength(20));
    demos.failNextPage();
    await demos.loadNext();
    expect(demos.items.value.error, isNotNull);
    expect(demos.items.value.value!.items, hasLength(20));
    await demos.loadNext();
    expect(demos.items.value.value!.items, hasLength(30));
    expect(demos.items.value.value!.hasNextPage, isFalse);
    expect(demos.resetList(), 'Back to page 1');
  });
}

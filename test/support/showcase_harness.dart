import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/showcase/showcase_entry.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// Shows one showcase page on its own, on a phone-sized screen so that
/// overflows are found.
Future<void> pumpShowcase(
  WidgetTester tester,
  Widget page, {
  Size size = const Size(360, 780),
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // Real requests, to servers inside the app only.
  final overrides = HttpOverrides.current;
  HttpOverrides.global = null;
  addTearDown(() => HttpOverrides.global = overrides);
  await tester.pumpWidget(MaterialApp(home: page));
  await tester.pump();
}

/// Lets timers and real input and output, such as an in-app server, finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// What the open entry shows as its result, or null before one.
String? shownResult(WidgetTester tester) {
  final result = find.byKey(const ValueKey('showcase-result'));
  return result.evaluate().isEmpty ? null : tester.widget<Text>(result).data;
}

ShowcaseEntry? _openEntry(WidgetTester tester) =>
    tester.widgetList<ShowcaseEntry>(find.byType(ShowcaseEntry)).firstOrNull;

/// Opens the entry titled [title] from the list, closing another one first.
Future<void> openEntry(WidgetTester tester, String title) async {
  if (_openEntry(tester)?.title == title) return;
  await closeEntry(tester);
  final row = find.text(title);
  await tester.ensureVisible(row.first);
  await tester.pump();
  await tester.tap(row.first);
  await settle(tester);
  expect(_openEntry(tester)?.title, title);
}

Future<void> closeEntry(WidgetTester tester) async {
  if (_openEntry(tester) == null) return;
  // Pops one at a time: a dialog or sheet may still be open above the entry.
  for (var i = 0; i < 3 && _openEntry(tester) != null; i++) {
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await settle(tester);
  }
  expect(_openEntry(tester), isNull);
}

/// Taps [target] in the entry titled [title], waits for a new result and returns
/// what is shown.
Future<String?> tapIn(WidgetTester tester, String title, Finder target) async {
  await openEntry(tester, title);
  await tester.ensureVisible(target.first);
  await tester.pump();
  final before = shownResult(tester);
  await tester.tap(target.first);
  // A streamed reply takes longer than one round.
  for (var round = 0; round < 4; round++) {
    await settle(tester);
    if (shownResult(tester) != before) break;
  }
  return shownResult(tester);
}

/// Checks that the page lists exactly [titles], in order, that every entry
/// opens, and that every button of it gives a result. An entry without buttons
/// of its own is tried with the control named in [firstControls].
Future<void> expectEveryEntryWorks(
  WidgetTester tester,
  List<String> titles, {
  Map<String, Finder> firstControls = const {},
}) async {
  final entries = tester
      .widget<ShowcasePage>(find.byType(ShowcasePage))
      .entries;
  expect(entries.map((e) => e.title), titles);

  for (final entry in entries) {
    final controls = {
      for (final action in entry.actions)
        action.label: find.widgetWithText(SecondaryButton, action.label),
      if (entry.actions.isEmpty) 'first control': firstControls[entry.title]!,
    };
    for (final MapEntry(key: name, value: control) in controls.entries) {
      final result = await tapIn(tester, entry.title, control);
      final reason = '${entry.title}: $name';
      expect(result, isNotNull, reason: reason);
      expect(result, isNotEmpty, reason: reason);
      expect(result, isNot(startsWith('Unexpected')), reason: reason);
      expect(tester.takeException(), isNull, reason: reason);
    }
  }
}

/// Opens every entry on a small phone with large text.
Future<void> expectEveryEntryFits(WidgetTester tester, Widget page) async {
  await pumpShowcase(tester, page, size: const Size(320, 568), textScale: 2);
  expect(tester.takeException(), isNull);
  final entries = tester
      .widget<ShowcasePage>(find.byType(ShowcasePage))
      .entries;
  for (final title in entries.map((e) => e.title)) {
    await openEntry(tester, title);
    expect(tester.takeException(), isNull, reason: title);
  }
}

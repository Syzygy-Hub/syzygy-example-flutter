import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/showcase/core/core_demos.dart';
import 'package:syzygy_example/showcase/core/core_showcase_screen.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

import '../support/app_harness.dart';
import '../support/showcase_harness.dart';

void main() {
  testWidgets('opens from the home screen', (tester) async {
    await startDemoApp(tester, signedIn: true);
    await tapText(tester, 'Showcase');
    await tapText(tester, 'Core');
    expect(find.byType(CoreShowcaseScreen), findsOneWidget);
  });

  testWidgets('every entry opens and every button gives a result', (
    tester,
  ) async {
    await pumpShowcase(tester, const CoreShowcaseScreen());
    await expectEveryEntryWorks(tester, const [
      'Errors',
      'Configuration',
      'Dependency injection',
      'Event bus',
      'Feature flags',
      'Lifecycle',
      'Logging',
      'Navigation and deep links',
      'Scheduling',
      'State',
      'Validation',
      'Version',
    ]);
  });

  testWidgets('every entry fits a small phone with large text', (tester) async {
    await expectEveryEntryFits(tester, const CoreShowcaseScreen());
  });

  test('demos show what Core does', () {
    final demos = CoreDemos();
    addTearDown(demos.dispose);
    expect(
      demos.showErrors().split('\n').map((line) => line.split(' ').first),
      ['type_mismatch', 'not_registered', 'circular_dependency', 'disposed'],
    );
    expect(demos.push('/members'), startsWith('Blocked'));
    expect(demos.openLink(''), contains('/user {id: 42}'));
    expect(demos.log(LogLevel.info), contains('info at 1000'));
  });
}

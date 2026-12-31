import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/showcase/foundation/foundation_showcase_screen.dart';

import '../support/app_harness.dart';
import '../support/showcase_harness.dart';

void main() {
  testWidgets('opens from the home screen', (tester) async {
    await startDemoApp(tester, signedIn: true);
    await tapText(tester, 'Showcase');
    await tapText(tester, 'Foundation');
    expect(find.byType(FoundationShowcaseScreen), findsOneWidget);
  });

  testWidgets('every entry opens and every button gives a result', (
    tester,
  ) async {
    await pumpShowcase(tester, const FoundationShowcaseScreen());
    await expectEveryEntryWorks(tester, const [
      'IDs',
      'Time',
      'Duration',
      'Version',
      'Configuration',
      'Errors',
      'Retryable errors',
      'Load state',
      'Paging',
      'Date formatting',
      'Logging contract',
      'Analytics contract',
      'Storage contract',
      'Network contract',
      'WebSocket contract',
      'Auth contract',
      'Connectivity contract',
      'Validation contract',
      'Test fixtures',
    ]);
  });

  testWidgets('every entry fits a small phone with large text', (tester) async {
    await expectEveryEntryFits(tester, const FoundationShowcaseScreen());
  });
}

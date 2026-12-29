import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/di/app_module.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  tearDown(resetDI);

  Future<void> init() => initDI(
    config: AppConfig(),
    secureStore: FakeSecureStore(),
    preferences: preferences(),
  );

  test('every registered type resolves', () async {
    await init();

    expect(registeredResolvers, hasLength(27));
    for (final resolve in registeredResolvers) {
      expect(resolve, returnsNormally);
    }
  });

  test('concurrent initialisation registers once', () async {
    final first = init();
    final second = init();

    expect(identical(first, second), isTrue);
    await first;
  });
}

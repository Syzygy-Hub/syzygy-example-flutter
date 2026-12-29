import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_example/config/app_config.dart';
import 'package:syzygy_example/core/api_client.dart';
import 'package:syzygy_example/di/app_module.dart';
import 'package:syzygy_example/features/activity/data/activity_repository.dart';
import 'package:syzygy_example/features/activity/presentation/activity_cubit.dart';
import 'package:syzygy_example/features/auth/domain/auth_repository.dart';
import 'package:syzygy_example/features/home/data/user_repository.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../support/app_harness.dart';
import '../support/fake_server.dart';
import '../support/fakes.dart';

/// Hands out pages when the test says so.
class _SlowRepository implements ActivityRepository {
  final asked = <(int, Completer<SyzygyPage<ActivityItem>>)>[];

  @override
  Future<SyzygyPage<ActivityItem>> page(int number) {
    final completer = Completer<SyzygyPage<ActivityItem>>();
    asked.add((number, completer));
    return completer.future;
  }
}

SyzygyPage<ActivityItem> _page(int number, String title) => SyzygyPage(
  items: [
    ActivityItem(id: title, title: title, createdAt: const SyzygyTimestamp(0)),
  ],
  totalCount: 2,
  pageNumber: number,
  pageSize: 1,
);

void main() {
  group('cubit', () {
    late FakeServer server;
    late ActivityCubit cubit;

    setUp(() async {
      server = FakeServer();
      await initDI(
        config: AppConfig(apiBaseUrl: 'https://api.example.com'),
        secureStore: FakeSecureStore(),
        transport: server,
        preferences: preferences(demoMode: false),
      );
      await appContainer.resolve<AuthRepository>().login(
        email: 'user@example.com',
        password: 'secret',
      );
      cubit = ActivityCubit(appContainer.resolve<ActivityRepository>());
    });
    tearDown(() async {
      await cubit.close();
      await resetDI();
    });

    test('pages are joined until the last', () async {
      await cubit.refresh();
      await cubit.loadNext();
      await cubit.loadNext();

      expect(cubit.state.value!.items, hasLength(45));
      expect(cubit.state.value!.hasNextPage, isFalse);
      final last = server.requests.last;
      expect(last.url, endsWith('/items?page=3&page_size=20'));
      expect(last.headers['Authorization'], 'Bearer access');
    });

    test('no items is empty', () async {
      server.itemCount = 0;
      await cubit.refresh();
      expect(cubit.state, isA<LoadStateEmpty<SyzygyPage<ActivityItem>>>());
    });

    test('a failed page keeps the list and retry asks for it again', () async {
      await cubit.refresh();
      server.failPaths['/items'] = 403;
      await cubit.loadNext();
      expect(cubit.state.error, ApiError.server);
      expect(cubit.refreshFailed, isFalse);
      expect(cubit.state.value!.items, hasLength(20));

      server.failPaths.clear();
      await cubit.retry();
      expect(cubit.state.value!.items, hasLength(40));
    });

    test('failures are told apart', () async {
      Matcher fails(ApiError error) => throwsA(error);
      Future<User> me() => appContainer.resolve<UserRepository>().me();

      server.user = {'name': 1};
      await expectLater(me(), fails(ApiError.unreadable));
      server.failPaths['/me'] = 404;
      await expectLater(me(), fails(ApiError.server));
      server
        ..failPaths['/me'] = 401
        ..refreshStatus = 401;
      await expectLater(me(), fails(ApiError.sessionEnded));
    });
  });

  test('dates are read with and without fractions of a second', () {
    int millis(String text) => ActivityItem.fromJson({
      'id': '1',
      'title': 'a',
      'created_at': text,
    }).createdAt.millisecondsSinceEpoch;
    final whole = DateTime.utc(2026, 3, 5, 12).millisecondsSinceEpoch;

    expect(millis('2026-03-05T12:00:00Z'), whole);
    expect(millis('2026-03-05T12:00:00.250Z'), whole + 250);
  });

  test('a refresh wins over a page still on its way', () async {
    final repository = _SlowRepository();
    final cubit = ActivityCubit(repository);
    addTearDown(cubit.close);
    unawaited(cubit.refresh());
    repository.asked[0].$2.complete(_page(1, 'old'));
    await pumpEventQueue();

    unawaited(cubit.loadNext());
    unawaited(cubit.loadNext());
    unawaited(cubit.refresh());
    expect(repository.asked.map((a) => a.$1), [1, 2, 1]);
    repository.asked[2].$2.complete(_page(1, 'new'));
    await pumpEventQueue();
    repository.asked[1].$2.complete(_page(2, 'late'));
    await pumpEventQueue();

    expect(cubit.state.value!.items.map((i) => i.title), ['new']);
  });

  testWidgets('scrolls through all 45 demo items', (tester) async {
    await startDemoApp(tester, signedIn: true);
    await tapText(tester, 'Activity');
    expect(find.text('Activity 1'), findsOneWidget);
    expect(find.text('5 min ago'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Activity 45'), 400);
    expect(find.text('Activity 45'), findsOneWidget);
  });

  testWidgets('error, retry, empty and pull to refresh', (tester) async {
    final server = FakeServer()
      ..failPaths['/items'] = 501
      ..itemCount = 0;
    await startRealApp(tester, server);
    await tapText(tester, 'Activity');
    expect(find.byType(SyzygyErrorView), findsOneWidget);

    server.failPaths.clear();
    await tapText(tester, 'Retry');
    expect(find.byType(EmptyStateView), findsOneWidget);

    server.itemCount = 3;
    await tester.fling(
      find.byIcon(Icons.inbox_outlined),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Real 3'), findsOneWidget);

    server.failPaths['/items'] = 501;
    await tester.fling(find.text('Real 1'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    // Above the list, where the pull was, as well as below it.
    expect(
      tester.getTopLeft(find.text(ApiError.server.message).first).dy,
      lessThan(tester.getTopLeft(find.text('Real 1')).dy),
    );
  });
}

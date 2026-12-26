import 'package:flutter_test/flutter_test.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';
import 'package:syzygy_example/features/features/data/fake_api_transport.dart';
import 'package:syzygy_example/features/features/data/fake_llm_transport.dart';
import 'package:syzygy_example/features/features/domain/counter.dart';
import 'package:syzygy_example/features/features/domain/event_demo.dart';
import 'package:syzygy_example/features/features/domain/network_demo.dart';
import 'package:syzygy_example/features/features/domain/stream_demo.dart';
import 'package:syzygy_example/features/features/domain/token_refresh_demo.dart';

void main() {
  FakeApiTransport server() => FakeApiTransport(latency: Duration.zero);

  test('a server error is shown and a retry succeeds', () async {
    final demo = NetworkDemo(server: server());
    addTearDown(demo.dispose);

    await demo.load(serverError: true);
    expect(
      demo.state,
      isA<NetworkFailure>().having(
        (s) => s.message,
        'message',
        'The server had a problem (HTTP 500).',
      ),
    );

    await demo.load();
    expect(demo.state, isA<NetworkSuccess>());
  });

  test('concurrent requests with an expired token refresh once', () async {
    final api = server();
    final demo = TokenRefreshDemo(server: api);
    addTearDown(demo.dispose);

    for (var round = 1; round <= 2; round++) {
      demo.expireToken();
      expect(demo.isExpired, isTrue);
      await demo.sendRequests();

      expect(demo.result!.succeeded, TokenRefreshDemo.requestCount);
      expect(demo.result!.refreshes, 1);
      expect(api.refreshCount, round);
      expect(demo.isExpired, isFalse);
    }
  });

  test('a valid token is not refreshed', () async {
    final demo = TokenRefreshDemo(server: server());
    addTearDown(demo.dispose);

    await demo.sendRequests();

    expect(demo.result!.succeeded, TokenRefreshDemo.requestCount);
    expect(demo.result!.refreshes, 0);
  });

  test('the subscriber receives published events until disposed', () async {
    final bus = EventBus();
    final demo = EventDemo(bus);

    demo
      ..publish()
      ..publish();
    await pumpEventQueue();
    expect(demo.received, ['SampleEvent #1', 'SampleEvent #2']);

    demo.dispose();
    bus.publish(const SampleEvent(3));
    await pumpEventQueue();
    expect(demo.received, hasLength(2));
  });

  test('the counter store reduces actions', () async {
    final store = createCounterStore();
    addTearDown(store.dispose);
    final states = <int>[];
    store.stream.listen(states.add);

    store
      ..dispatch(CounterAction.increment)
      ..dispatch(CounterAction.increment)
      ..dispatch(CounterAction.decrement)
      ..dispatch(CounterAction.reset);
    await pumpEventQueue();

    expect(states, [1, 2, 1, 0]);
  });

  test('a stream delivers the reply piece by piece', () async {
    final demo = StreamDemo(
      transport: const FakeLlmTransport(delay: Duration.zero),
    );
    addTearDown(demo.dispose);
    final lengths = <int>{};
    demo.addListener(() => lengths.add(demo.text.length));

    demo.start();
    await _until(() => demo.status != StreamStatus.streaming);

    expect(demo.status, StreamStatus.done);
    expect(demo.text, FakeLlmTransport.reply);
    expect(lengths.length, greaterThan(5));
  });

  test('cancel stops the stream and keeps the partial reply', () async {
    final demo = StreamDemo(
      transport: const FakeLlmTransport(delay: Duration(milliseconds: 5)),
    );
    addTearDown(demo.dispose);

    demo.start();
    await _until(() => demo.text.isNotEmpty);
    demo.cancel();
    await _until(() => demo.status != StreamStatus.streaming);
    final partial = demo.text;
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(demo.status, StreamStatus.cancelled);
    expect(demo.text, partial);
    expect(partial.length, lessThan(FakeLlmTransport.reply.length));
  });
}

Future<void> _until(bool Function() done) async {
  for (var i = 0; i < 1000 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
  expect(done(), isTrue, reason: 'timed out');
}

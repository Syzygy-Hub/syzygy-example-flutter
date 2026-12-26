import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';

enum CounterAction { increment, decrement, reset }

typedef CounterStore = StateStore<int, CounterAction>;

CounterStore createCounterStore() => CounterStore(
  0,
  reducer: (count, action) => switch (action) {
    CounterAction.increment => count + 1,
    CounterAction.decrement => count - 1,
    CounterAction.reset => 0,
  },
);

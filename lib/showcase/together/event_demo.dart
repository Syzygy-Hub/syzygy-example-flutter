import 'package:flutter/foundation.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';

class SampleEvent {
  const SampleEvent(this.number);

  final int number;
}

/// Publishes on the Core [EventBus] and records what its subscriber receives.
class EventDemo extends ChangeNotifier {
  EventDemo(this._bus) {
    _subscription = _bus.subscribe<SampleEvent>((event) {
      _received.add('SampleEvent #${event.number}');
      notifyListeners();
    });
  }

  final EventBus _bus;
  late final SubscriptionToken _subscription;
  final List<String> _received = [];
  int _published = 0;

  /// Oldest first.
  List<String> get received => List.unmodifiable(_received);

  void publish() => _bus.publish(SampleEvent(++_published));

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

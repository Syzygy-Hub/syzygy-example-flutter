import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

/// Keeps Demo mode's tokens under names of their own, so a demo session and a
/// real one never mix.
class DemoSecureStore implements SecureStoreAdapter {
  const DemoSecureStore(this._store);

  final SecureStoreAdapter _store;

  static String _name(String key) => 'demo.$key';

  @override
  Future<String?> read(String key) => _store.read(_name(key));

  @override
  Future<void> write(String key, String value) =>
      _store.write(_name(key), value);

  @override
  Future<void> delete(String key) => _store.delete(_name(key));
}

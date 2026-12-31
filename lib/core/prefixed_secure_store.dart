import 'package:syzygy_services_flutter/syzygy_services_flutter.dart';

/// Keeps values under names of their own, so that demo tokens, real tokens and
/// the assistant's keys never mix and can be cleared one without the other.
class PrefixedSecureStore implements SecureStoreAdapter {
  const PrefixedSecureStore(this._store, this._prefix);

  final SecureStoreAdapter _store;
  final String _prefix;

  @override
  Future<String?> read(String key) => _store.read('$_prefix$key');

  @override
  Future<void> write(String key, String value) =>
      _store.write('$_prefix$key', value);

  @override
  Future<void> delete(String key) => _store.delete('$_prefix$key');
}

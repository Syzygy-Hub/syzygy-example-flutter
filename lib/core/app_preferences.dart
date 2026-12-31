import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

/// The settings kept in ordinary storage. Secrets never go here.
class AppPreferences {
  const AppPreferences(this.storage);

  static const _demoMode = StorageKey('demo_mode', BoolStorageCodec());
  static const _appearance = StorageKey('appearance', StringStorageCodec());

  /// For settings that a feature keeps itself.
  final StorageProvider storage;

  /// On unless it was turned off. An unreadable value means on.
  Future<bool> isDemoMode() async {
    try {
      return await storage.get(_demoMode) ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> setDemoMode(bool on) => storage.set(on, _demoMode);

  /// Follows the system unless another choice was saved.
  Future<ThemeMode> appearance() async {
    try {
      final name = await storage.get(_appearance);
      return ThemeMode.values.asNameMap()[name] ?? ThemeMode.system;
    } catch (_) {
      return ThemeMode.system;
    }
  }

  Future<void> setAppearance(ThemeMode mode) =>
      storage.set(mode.name, _appearance);
}

/// Foundation's [StorageProvider] over `shared_preferences`.
class SharedPreferencesStorage implements StorageProvider {
  final _preferences = SharedPreferencesAsync();

  @override
  Future<T?> get<T>(StorageKey<T> key) async {
    final encoded = await _preferences.getString(key.identifier);
    return encoded == null ? key.defaultValue : key.decode(encoded);
  }

  @override
  Future<void> set<T>(T value, StorageKey<T> key) =>
      _preferences.setString(key.identifier, key.encode(value));

  @override
  Future<void> remove<T>(StorageKey<T> key) =>
      _preferences.remove(key.identifier);

  @override
  Future<void> clear() => _preferences.clear();
}

import 'dart:convert';

import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

import '../domain/ai_settings.dart';

/// Keeps the settings in ordinary storage and the keys in secure storage, one
/// entry for each provider.
class AiSettingsStore {
  const AiSettingsStore({
    required StorageProvider settings,
    required StorageProvider keys,
  }) : _settings = settings,
       _keys = keys;

  static const _settingsKey = StorageKey('ai_settings', StringStorageCodec());

  final StorageProvider _settings;
  final StorageProvider _keys;

  static StorageKey<String> _entry(AssistantProvider provider) =>
      StorageKey.string('api_key.${provider.name}');

  /// The saved settings, or the first ones when there are none to read.
  Future<AiSettings> settings() async {
    try {
      final text = await _settings.get(_settingsKey);
      if (text == null) return const AiSettings();
      return AiSettings.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      return const AiSettings();
    }
  }

  Future<void> saveSettings(AiSettings settings) =>
      _settings.set(jsonEncode(settings.toJson()), _settingsKey);

  Future<String?> key(AssistantProvider provider) =>
      _keys.get(_entry(provider));

  Future<void> saveKey(AssistantProvider provider, String key) =>
      _keys.set(key, _entry(provider));

  Future<void> removeKey(AssistantProvider provider) =>
      _keys.remove(_entry(provider));
}

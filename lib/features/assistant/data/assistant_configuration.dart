import 'package:flutter/foundation.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';

import '../domain/ai_settings.dart';
import 'ai_settings_store.dart';
import 'custom_service.dart';

/// The secure store refused the key, so nothing was saved.
class KeyNotSaved implements Exception {
  const KeyNotSaved();
}

/// The saved AI settings, and the provider they lead to.
class AssistantConfiguration extends ChangeNotifier {
  AssistantConfiguration({
    required this.isDemoMode,
    required AiSettingsStore store,
    required LLMProvider demoProvider,
    AITransport? transport,
  }) : _store = store,
       _demoProvider = demoProvider,
       _transport = transport;

  final bool isDemoMode;
  final AiSettingsStore _store;
  final LLMProvider _demoProvider;

  /// Null uses the library's own.
  final AITransport? _transport;

  AiSettings _settings = const AiSettings();

  /// The keys themselves are read only when a request is sent.
  final _withKey = <AssistantProvider>{};

  /// Called when messages would go somewhere else than before.
  VoidCallback? onProviderChange;

  AiSettings get settings => _settings;
  bool hasKey(AssistantProvider provider) => _withKey.contains(provider);

  /// The provider in use: the demo one in Demo mode and without a key.
  AssistantProvider get provider => isDemoMode || !hasKey(_settings.provider)
      ? AssistantProvider.demo
      : _settings.provider;

  String get model => _settings.valuesOf(provider).model;

  String get label => provider == AssistantProvider.demo
      ? 'Using: Demo assistant'
      : 'Using: ${provider.title}, $model';

  Future<void> load() async {
    _settings = await _store.settings();
    for (final provider in AssistantProvider.values) {
      if (provider == AssistantProvider.demo) continue;
      try {
        if ((await _store.key(provider) ?? '').isNotEmpty) {
          _withKey.add(provider);
        }
      } catch (_) {
        // An unreadable key counts as none, and the screen says which
        // assistant is in use.
      }
    }
  }

  /// Saves [settings], and [key] for their provider unless it is null. The key
  /// goes first: when that fails with [KeyNotSaved], nothing else is saved.
  Future<void> save(AiSettings settings, {String? key}) => _change(() async {
    if (key != null) {
      try {
        await _store.saveKey(settings.provider, key);
      } catch (_) {
        throw const KeyNotSaved();
      }
      _withKey.add(settings.provider);
    }
    await _store.saveSettings(settings);
    _settings = settings;
  });

  Future<void> removeKey(AssistantProvider provider) => _change(() async {
    await _store.removeKey(provider);
    _withKey.remove(provider);
  });

  LLMProvider makeProvider() {
    final used = provider;
    final address = _settings.valuesOf(used).address;
    Future<String?> key() => _store.key(used);
    return switch (used) {
      AssistantProvider.demo => _demoProvider,
      AssistantProvider.openAI => OpenAICompatibleProvider(
        baseUrl: address,
        apiKey: key,
        transport: _transport,
      ),
      AssistantProvider.claude => ClaudeProvider(
        apiKey: key,
        transport: _transport,
      ),
      AssistantProvider.custom => CustomLLMProvider(
        customServiceSpec(url: address, apiKey: key),
        transport: _transport,
      ),
    };
  }

  Future<void> _change(Future<void> Function() work) async {
    (AssistantProvider, String) target() =>
        (provider, _settings.valuesOf(provider).address);
    final before = target();
    try {
      await work();
    } finally {
      if (target() != before) onProviderChange?.call();
      notifyListeners();
    }
  }
}

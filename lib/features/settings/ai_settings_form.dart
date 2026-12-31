import 'package:flutter/widgets.dart';

import '../assistant/data/assistant_configuration.dart';
import '../assistant/domain/ai_settings.dart';

/// What is being edited on "AI Settings". Nothing is used until it is saved.
class AiSettingsForm extends ChangeNotifier {
  AiSettingsForm(this._configuration)
    : _provider = _configuration.settings.provider {
    _show(_configuration.settings.valuesOf(_provider));
  }

  final AssistantConfiguration _configuration;

  final address = TextEditingController();
  final model = TextEditingController();
  final key = TextEditingController();

  /// Edits to the providers not on screen. Only the one on screen is saved.
  final _drafts = <AssistantProvider, ProviderValues>{};
  AssistantProvider _provider;
  bool _disposed = false;

  String? addressError;
  String? modelError;

  /// What saving or removing led to, or null.
  ({String message, bool isError})? notice;

  AssistantProvider get provider => _provider;

  set provider(AssistantProvider value) {
    if (value == _provider) return;
    _drafts[_provider] = (address: address.text, model: model.text);
    _provider = value;
    _show(_drafts[value] ?? _configuration.settings.valuesOf(value));
    // A typed key belongs to the provider it was typed for.
    key.clear();
    _clearMessages();
    notifyListeners();
  }

  Future<void> save() async {
    _clearMessages();
    final values = (address: address.text.trim(), model: model.text.trim());
    if (_provider != AssistantProvider.demo) {
      if (values.model.isEmpty) modelError = 'Enter a model.';
      if (_provider.addressLabel != null &&
          !AiSettings.isValidAddress(values.address)) {
        addressError = 'Enter a valid https address.';
      }
    }
    if (modelError != null || addressError != null) return notifyListeners();

    final newKey = key.text.trim();
    try {
      await _configuration.save(
        _configuration.settings.choosing(_provider, values),
        key: newKey.isEmpty ? null : newKey,
      );
      if (_disposed) return;
      key.clear();
      notice = (message: 'Saved', isError: false);
    } on KeyNotSaved {
      _fail('The key could not be saved, so nothing was saved.');
    } catch (_) {
      _fail('The settings could not be saved. Please try again.');
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> removeKey() async {
    _clearMessages();
    try {
      await _configuration.removeKey(_provider);
    } catch (_) {
      _fail('The key could not be removed.');
    }
    if (!_disposed) notifyListeners();
  }

  void _show(ProviderValues values) {
    address.text = values.address;
    model.text = values.model;
  }

  void _fail(String message) => notice = (message: message, isError: true);

  void _clearMessages() {
    addressError = null;
    modelError = null;
    notice = null;
  }

  @override
  void dispose() {
    _disposed = true;
    address.dispose();
    model.dispose();
    key.dispose();
    super.dispose();
  }
}

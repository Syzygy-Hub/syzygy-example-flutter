/// The services the assistant can use.
enum AssistantProvider {
  demo('Demo'),
  openAI('OpenAI-style', addressLabel: 'Base URL'),
  claude('Claude'),
  custom('Custom', addressLabel: 'URL');

  const AssistantProvider(this.title, {this.addressLabel});

  final String title;

  /// What the address field is called, or null when there is none.
  final String? addressLabel;
}

typedef ProviderValues = ({String address, String model});

/// The values of "AI Settings" that are not secret. Each provider keeps its
/// own.
class AiSettings {
  const AiSettings({
    this.provider = AssistantProvider.demo,
    Map<AssistantProvider, ProviderValues> values = const {},
  }) : _values = values;

  factory AiSettings.fromJson(Map<String, dynamic> json) => AiSettings(
    provider: AssistantProvider.values.byName(json['provider'] as String),
    values: {
      for (final MapEntry(:key, :value)
          in (json['values'] as Map<String, dynamic>).entries)
        AssistantProvider.values.byName(key): (
          address: value['address'] as String,
          model: value['model'] as String,
        ),
    },
  );

  static const Map<AssistantProvider, ProviderValues> _defaults = {
    AssistantProvider.openAI: (address: 'https://api.openai.com/v1', model: ''),
    AssistantProvider.claude: (address: '', model: 'claude-opus-5-6'),
  };

  final AssistantProvider provider;
  final Map<AssistantProvider, ProviderValues> _values;

  ProviderValues valuesOf(AssistantProvider provider) =>
      _values[provider] ?? _defaults[provider] ?? (address: '', model: '');

  /// These settings with [provider] chosen and its [values] replaced.
  AiSettings choosing(AssistantProvider provider, ProviderValues values) =>
      AiSettings(provider: provider, values: {..._values, provider: values});

  Map<String, dynamic> toJson() => {
    'provider': provider.name,
    'values': {
      for (final MapEntry(:key, :value) in _values.entries)
        key.name: {'address': value.address, 'model': value.model},
    },
  };

  /// `https`, or `http` to this device only.
  static bool isValidAddress(String text) {
    if (text.contains(RegExp(r'\s'))) return false;
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      return false;
    }
    return uri.scheme == 'https' ||
        (uri.scheme == 'http' &&
            const {'localhost', '127.0.0.1', '::1'}.contains(uri.host));
  }
}

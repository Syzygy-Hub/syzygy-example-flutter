import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../di/app_module.dart';
import '../assistant/data/assistant_configuration.dart';
import '../assistant/domain/ai_settings.dart';
import 'ai_settings_form.dart';

class AiSettingsScreen extends StatefulWidget {
  const AiSettingsScreen({super.key});

  @override
  State<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends State<AiSettingsScreen> {
  final _configuration = appContainer.resolve<AssistantConfiguration>();
  late final _form = AiSettingsForm(_configuration);

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  void _save() {
    // The keyboard would cover the result.
    FocusScope.of(context).unfocus();
    _form.save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SyzygyAppBar(
        title: 'AI Settings',
        leading: AppBackButton(),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([_configuration, _form]),
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                _InUse(_configuration),
                Dropdown<AssistantProvider>(
                  label: 'Provider',
                  value: _form.provider,
                  options: AssistantProvider.values,
                  onChanged: (provider) => _form.provider = provider,
                  optionTitle: (provider) => provider.title,
                ),
                if (_form.provider != AssistantProvider.demo) ..._fields(),
                const InlineAlert(
                  message:
                      'A key stored on a device can be extracted. A production '
                      'app should call its own server.',
                  variant: AlertVariant.warning,
                ),
                if (_form.notice case (:final message, :final isError))
                  InlineAlert(
                    message: message,
                    variant: isError
                        ? AlertVariant.error
                        : AlertVariant.success,
                  ),
                PrimaryButton(label: 'Save', onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _fields() => [
    if (_form.provider.addressLabel case final label?)
      TextInput(
        label: label,
        controller: _form.address,
        hintText: 'https://',
        errorText: _form.addressError,
        keyboardType: TextInputType.url,
      ),
    TextInput(
      label: 'Model',
      controller: _form.model,
      errorText: _form.modelError,
    ),
    SyzygyThemeProvider(
      theme: SyzygyThemeProvider.of(context),
      // The input is made for passwords, so its button is renamed.
      strings: SyzygyThemeProvider.stringsOf(
        context,
      ).copyWith(showPassword: 'Show key', hidePassword: 'Hide key'),
      child: SecureInput(
        label: 'API key',
        controller: _form.key,
        // Not a password: password managers must not offer to fill or save it.
        autofillHints: null,
      ),
    ),
    if (_configuration.hasKey(_form.provider)) ...[
      Semantics(
        label: 'Key saved',
        excludeSemantics: true,
        child: const ListRow(
          title: '••••••••',
          subtitle: 'Key saved',
          leading: Icon(Icons.key_outlined),
        ),
      ),
      SecondaryButton(label: 'Remove key', onPressed: _form.removeKey),
    ],
  ];
}

class _InUse extends StatelessWidget {
  const _InUse(this.configuration);

  final AssistantConfiguration configuration;

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          configuration.label,
          style: theme.typography.body.copyWith(color: theme.colors.onSurface),
        ),
        if (configuration.isDemoMode)
          Text(
            'Demo mode is on, so the demo assistant is used.',
            style: theme.typography.subheadline.copyWith(
              color: theme.colors.textSecondary,
            ),
          ),
      ],
    );
  }
}

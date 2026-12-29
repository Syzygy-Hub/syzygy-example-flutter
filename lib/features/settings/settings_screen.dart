import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../config/app_server.dart';
import '../../core/constants/app_constants.dart';
import '../../di/app_module.dart';
import '../../theme/appearance_controller.dart';
import '../../navigation/app_router.dart';
import '../assistant/data/assistant_configuration.dart';
import '../auth/data/auth_session.dart';
import '../auth/domain/auth_repository.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Turning Demo mode off asks first. Either way the app starts over, so this
  /// screen is gone afterwards.
  Future<void> _setDemoMode(BuildContext context, bool on) async {
    if (!on) {
      final confirmed = await ConfirmDialog.show(
        context,
        title: 'Turn off Demo mode?',
        message: 'You will be signed out and the demo data is cleared.',
        confirmLabel: 'Turn off',
        cancelLabel: 'Cancel',
        isDestructive: true,
      );
      if (!confirmed) return;
    }
    await switchDemoMode(on: on);
  }

  @override
  Widget build(BuildContext context) {
    final server = appContainer.resolve<AppServer>();
    final environment = appContainer.resolve<ConfigRegistry>().environment.name;
    final assistant = appContainer.resolve<AssistantConfiguration>();
    final signedIn = appContainer.resolve<AuthSession>().isSignedIn;

    return Scaffold(
      appBar: const SyzygyAppBar(title: 'Settings', leading: AppBackButton()),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            ListRow(
              title: 'Demo mode',
              subtitle: 'Everything is answered inside the app',
              trailing: Switch(
                value: server.isDemo,
                onChanged: (on) => _setDemoMode(context, on),
              ),
            ),
            const _AppearancePicker(),
            ListenableBuilder(
              listenable: assistant,
              builder: (context, _) => ListRow(
                title: 'AI Settings',
                subtitle: assistant.label,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(
                  signedIn ? AppRoutes.aiSettings : AppRoutes.loginAiSettings,
                ),
              ),
            ),
            const SectionHeader(title: 'About'),
            const ListRow(title: 'Version', subtitle: AppConstants.version),
            ListRow(
              title: 'Environment',
              subtitle:
                  '${environment[0].toUpperCase()}${environment.substring(1)}',
            ),
            ListRow(title: 'Server', subtitle: server.description),
            if (signedIn) ...[
              const SizedBox(height: AppSpacing.lg),
              DestructiveButton(
                label: 'Sign out',
                onPressed: () =>
                    appContainer.resolve<AuthRepository>().logout(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AppearancePicker extends StatelessWidget {
  const _AppearancePicker();

  @override
  Widget build(BuildContext context) {
    final appearance = appContainer.resolve<AppearanceController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Appearance'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: ListenableBuilder(
            listenable: appearance,
            builder: (context, _) => SegmentedControl<ThemeMode>(
              options: const [
                ThemeMode.system,
                ThemeMode.light,
                ThemeMode.dark,
              ],
              selection: appearance.mode,
              onChanged: appearance.setMode,
              optionTitle: (mode) => switch (mode) {
                ThemeMode.system => 'System',
                ThemeMode.light => 'Light',
                ThemeMode.dark => 'Dark',
              },
            ),
          ),
        ),
      ],
    );
  }
}

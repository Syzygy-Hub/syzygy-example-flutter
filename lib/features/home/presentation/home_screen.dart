import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../navigation/app_router.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SyzygyAppBar(title: AppConstants.appName),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const SectionHeader(title: 'Welcome!'),
            ListRow(
              title: 'Features',
              subtitle: 'Try the Syzygy libraries',
              leading: const Icon(Icons.widgets_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.features),
            ),
            ListRow(
              title: 'Foundation',
              subtitle: 'Every Foundation feature',
              leading: const Icon(Icons.layers_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.foundationShowcase),
            ),
            ListRow(
              title: 'Core',
              subtitle: 'Every Core feature',
              leading: const Icon(Icons.hub_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.coreShowcase),
            ),
            ListRow(
              title: 'Services',
              subtitle: 'Every Services area',
              leading: const Icon(Icons.cloud_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.servicesShowcase),
            ),
            ListRow(
              title: 'UI',
              subtitle: 'Forms, states, lists and more',
              leading: const Icon(Icons.dashboard_customize_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.uiShowcase),
            ),
            ListRow(
              title: 'AI',
              subtitle: 'Chat, tools, memory and connectors',
              leading: const Icon(Icons.auto_awesome_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.aiShowcase),
            ),
            ListRow(
              title: 'Settings',
              subtitle: 'Environment and sign out',
              leading: const Icon(Icons.settings_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.settings),
            ),
          ],
        ),
      ),
    );
  }
}

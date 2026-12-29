import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../navigation/app_router.dart';

/// The list of showcase pages: one that joins the layers, then one per layer.
class ShowcaseScreen extends StatelessWidget {
  const ShowcaseScreen({super.key});

  static const _pages = [
    (
      'Together',
      'The layers working as one',
      Icons.widgets_outlined,
      AppRoutes.together,
    ),
    (
      'Foundation',
      'Shared types and contracts',
      Icons.layers_outlined,
      AppRoutes.foundationShowcase,
    ),
    (
      'Core',
      'State, events, navigation and more',
      Icons.hub_outlined,
      AppRoutes.coreShowcase,
    ),
    (
      'Services',
      'Networking, sign-in, storage and more',
      Icons.cloud_outlined,
      AppRoutes.servicesShowcase,
    ),
    (
      'UI',
      'Forms, states, lists and more',
      Icons.dashboard_customize_outlined,
      AppRoutes.uiShowcase,
    ),
    (
      'AI',
      'Chat, tools, memory and connectors',
      Icons.auto_awesome_outlined,
      AppRoutes.aiShowcase,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SyzygyAppBar(title: 'Showcase', leading: AppBackButton()),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            for (final (title, subtitle, icon, route) in _pages)
              ListRow(
                title: title,
                subtitle: subtitle,
                leading: Icon(icon),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(route),
              ),
          ],
        ),
      ),
    );
  }
}

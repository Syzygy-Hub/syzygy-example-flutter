import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../../di/app_module.dart';
import '../../../navigation/app_router.dart';
import '../data/user_repository.dart';
import 'user_cubit.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => UserCubit(appContainer.resolve<UserRepository>())..load(),
      child: Scaffold(
        appBar: const SyzygyAppBar(title: 'Home'),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              const _Greeting(),
              ListRow(
                title: 'Activity',
                subtitle: 'What happened lately',
                leading: const Icon(Icons.history),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(AppRoutes.activity),
              ),
              ListRow(
                title: 'Assistant',
                subtitle: 'Chat, and change the theme by asking',
                leading: const Icon(Icons.auto_awesome_outlined),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(AppRoutes.assistant),
              ),
              ListRow(
                title: 'Showcase',
                subtitle: 'Try the Syzygy libraries',
                leading: const Icon(Icons.widgets_outlined),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(AppRoutes.showcase),
              ),
              ListRow(
                title: 'Settings',
                subtitle: 'Demo mode, appearance and sign out',
                leading: const Icon(Icons.settings_outlined),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(AppRoutes.settings),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    return BlocBuilder<UserCubit, LoadState<User>>(
      builder: (context, state) {
        final name = state.value?.name;
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Semantics(
                header: true,
                child: Text(
                  name == null ? 'Hello' : 'Hello, $name',
                  style: theme.typography.title.copyWith(
                    color: theme.colors.onSurface,
                  ),
                ),
              ),
              if (state.error case final error?) ...[
                InlineAlert(
                  message: error.message,
                  variant: AlertVariant.error,
                ),
                GhostButton(
                  label: 'Retry',
                  onPressed: context.read<UserCubit>().load,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

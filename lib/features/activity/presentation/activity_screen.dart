import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../../di/app_module.dart';
import '../data/activity_repository.dart';
import 'activity_cubit.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          ActivityCubit(appContainer.resolve<ActivityRepository>())..refresh(),
      child: Scaffold(
        appBar: const SyzygyAppBar(title: 'Activity', leading: AppBackButton()),
        body: SafeArea(
          child: BlocBuilder<ActivityCubit, ActivityState>(
            builder: (context, state) {
              final cubit = context.read<ActivityCubit>();
              final error = cubit.refreshFailed ? state.error : null;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: InlineAlert(
                        message: error.message,
                        variant: AlertVariant.error,
                      ),
                    ),
                  Expanded(
                    child: PullToRefresh(
                      onRefresh: cubit.refresh,
                      // The empty and error views can be pulled too.
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(
                          physics: const AlwaysScrollableScrollPhysics(),
                        ),
                        child: PagedList<ActivityItem>(
                          state: state,
                          loadNext: cubit.loadNext,
                          retry: cubit.retry,
                          row: (context, item) => ListRow(
                            title: item.title,
                            trailing: FormattedDateText(
                              timestamp: item.createdAt,
                              style: SyzygyDateStyle.relative,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

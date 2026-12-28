import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../navigation/app_router.dart';
import '../showcase_entry.dart';
import 'ui_demos.dart';

/// One entry per UI feature added in 3.5.7.
class UiShowcaseScreen extends StatefulWidget {
  const UiShowcaseScreen({super.key});

  @override
  State<UiShowcaseScreen> createState() => _UiShowcaseScreenState();
}

class _UiShowcaseScreenState extends State<UiShowcaseScreen> {
  final _demos = UiDemos();

  @override
  void dispose() {
    _demos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final demos = _demos;
    return Scaffold(
      appBar: SyzygyAppBar(
        title: 'UI',
        leading: AppBackButton(onPressed: () => context.go(AppRoutes.home)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShowcaseEntry(
                title: 'Forms',
                summary:
                    'The first message shows once the value changes, or on '
                    'submit.',
                control: ValueListenableBuilder(
                  valueListenable: demos.form,
                  builder: (context, form, _) => ValidatedFormField<String>(
                    // A new round forgets that the value changed.
                    key: ValueKey(form.round),
                    label: 'Name',
                    value: form.name,
                    rules: demos.nameRules,
                    showErrors: form.submitted,
                    child: TextField(
                      controller: demos.nameController,
                      onChanged: demos.typeName,
                    ),
                  ),
                ),
                actions: [
                  ShowcaseAction('Submit', (_) => demos.submit()),
                  ShowcaseAction('Reset form', (_) => demos.resetForm()),
                ],
              ),
              ShowcaseEntry(
                title: 'Screen states',
                summary:
                    'One view for loading, content, empty and errors, from a '
                    'fake load.',
                control: SizedBox(
                  height: 260,
                  child: ValueListenableBuilder(
                    valueListenable: demos.screen,
                    builder: (context, state, _) => LoadStateView<String>(
                      state: state,
                      retry: demos.load,
                      content: (context, value) => Center(child: Text(value)),
                    ),
                  ),
                ),
                actions: [
                  ShowcaseAction('Loading', (_) => demos.startLoading()),
                  ShowcaseAction('Loaded', (_) => demos.load()),
                  ShowcaseAction('Empty', (_) => demos.showEmpty()),
                  ShowcaseAction('Timeout', (_) => demos.failRetryable()),
                  ShowcaseAction('Forbidden', (_) => demos.failFinal()),
                  ShowcaseAction('Failed refresh', (_) => demos.failRefresh()),
                ],
              ),
              ShowcaseEntry(
                title: 'Offline banner',
                summary:
                    'Follows a detector. The switch reports to it, in place '
                    'of a real one. Unknown shows no banner.',
                control: Column(
                  children: [
                    ConnectivityBanner(provider: demos.detector),
                    StreamBuilder<ConnectivityState>(
                      stream: demos.detector.stateStream,
                      initialData: demos.detector.state,
                      builder: (context, snapshot) => Row(
                        children: [
                          const Expanded(child: Text('Pretend offline')),
                          Switch(
                            value:
                                snapshot.data == ConnectivityState.disconnected,
                            onChanged: (offline) => demos.report(
                              offline
                                  ? ConnectivityState.disconnected
                                  : ConnectivityState.connected,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  ShowcaseAction(
                    'Unknown',
                    (_) => demos.report(ConnectivityState.unknown),
                  ),
                ],
              ),
              ShowcaseEntry(
                title: 'Dates',
                summary: 'A formatter for the date field and for text.',
                control: ValueListenableBuilder(
                  valueListenable: demos.date,
                  builder: (context, date, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DatePickerField(
                        label: 'Date',
                        date: date,
                        style: SyzygyDateStyle.medium,
                        onDateChange: (picked) => demos.date.value = picked,
                      ),
                      FormattedDateText(
                        timestamp: SyzygyTimestamp(date.millisecondsSinceEpoch),
                        style: SyzygyDateStyle.relative,
                      ),
                    ],
                  ),
                ),
                actions: [
                  ShowcaseAction(
                    'Short',
                    (_) => demos.format(SyzygyDateStyle.short),
                  ),
                  ShowcaseAction(
                    'Medium',
                    (_) => demos.format(SyzygyDateStyle.medium),
                  ),
                  ShowcaseAction(
                    'Time',
                    (_) => demos.format(SyzygyDateStyle.time),
                  ),
                  ShowcaseAction(
                    '5 minutes later',
                    (_) => demos.format(
                      SyzygyDateStyle.relative,
                      ago: const Duration(minutes: 5),
                    ),
                  ),
                  ShowcaseAction(
                    '2 days before',
                    (_) => demos.format(
                      SyzygyDateStyle.relative,
                      ago: const Duration(days: -2),
                    ),
                  ),
                ],
              ),
              ShowcaseEntry(
                title: 'Paged list',
                summary:
                    'Thirty fake rows, ten at a time, loaded as you scroll.',
                control: SizedBox(
                  height: 240,
                  child: ValueListenableBuilder(
                    valueListenable: demos.items,
                    builder: (context, state, _) => PagedList<int>(
                      state: state,
                      loadNext: demos.loadNext,
                      retry: demos.loadNext,
                      row: (context, item) => ListRow(title: 'Row $item'),
                    ),
                  ),
                ),
                actions: [
                  ShowcaseAction('Fail next page', (_) => demos.failNextPage()),
                  ShowcaseAction('Start again', (_) => demos.resetList()),
                ],
              ),
              ShowcaseEntry(
                title: 'Button tracking',
                summary:
                    'Only the named button is recorded, in memory. Its title '
                    'is never used.',
                control: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    PrimaryButton(
                      label: 'Named',
                      onPressed: () {},
                      trackingName: 'showcase_save',
                      logger: demos.logger,
                      analytics: demos.analytics,
                    ),
                    SecondaryButton(
                      label: 'Unnamed',
                      onPressed: () {},
                      logger: demos.logger,
                      analytics: demos.analytics,
                    ),
                  ],
                ),
                actions: [
                  ShowcaseAction('Show recorded', (_) => demos.recorded()),
                  ShowcaseAction('Forget', (_) => demos.clearRecorded()),
                ],
              ),
              ShowcaseEntry(
                title: 'Image loading',
                summary:
                    'Images from a server inside the app. Refused and failed '
                    'loads show the fallback and record the host and reason.',
                control: ValueListenableBuilder(
                  valueListenable: demos.image,
                  builder: (context, url, _) => Center(
                    child: SizedBox.square(
                      dimension: 96,
                      child: LazyImageView(
                        url: url,
                        semanticLabel: 'Sample image',
                        logger: demos.imageLog,
                      ),
                    ),
                  ),
                ),
                actions: [
                  ShowcaseAction('Good', (_) => demos.showImage('ok.png')),
                  ShowcaseAction('Missing', (_) => demos.showImage('no.png')),
                  ShowcaseAction(
                    'Too large',
                    (_) => demos.showImage('big.png'),
                  ),
                  ShowcaseAction(
                    'Bad redirect',
                    (_) => demos.showImage('elsewhere.png'),
                  ),
                  ShowcaseAction(
                    'File address',
                    (_) => demos.showFileAddress(),
                  ),
                  ShowcaseAction(
                    'Show warning',
                    (_) => demos.imageLog.entries.isEmpty
                        ? 'No failed load'
                        : '${demos.imageLog.entries.last.metadata}',
                  ),
                ],
              ),
              ShowcaseEntry(
                title: 'Phone numbers',
                summary:
                    'Grouped for the chosen country when you leave the field.',
                control: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PhoneInput(
                      label: 'Phone',
                      onChanged: (value) => demos.phone.value = value.formatted,
                    ),
                    ValueListenableBuilder(
                      valueListenable: demos.phone,
                      builder: (context, formatted, _) =>
                          Text('Reported: $formatted'),
                    ),
                  ],
                ),
                actions: [
                  ShowcaseAction('Examples', (_) => demos.phoneTable()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

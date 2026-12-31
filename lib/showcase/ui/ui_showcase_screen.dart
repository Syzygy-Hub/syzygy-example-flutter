import 'package:flutter/material.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../connectivity_picker.dart';
import '../showcase_entry.dart';
import 'gallery/buttons_gallery.dart';
import 'gallery/display_gallery.dart';
import 'gallery/feedback_gallery.dart';
import 'gallery/inputs_gallery.dart';
import 'gallery/layout_gallery.dart';
import 'gallery/navigation_gallery.dart';
import 'gallery/overlays_gallery.dart';
import 'gallery/theme_gallery.dart';
import 'ui_demos.dart';

/// The UI features new in 3.5.7, then a gallery of every component.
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
    return ShowcasePage(
      title: 'UI',
      entries: [
        ShowcaseEntry(
          title: 'Screen state',
          summary:
              'LoadStateView: one view for loading, content, empty and errors, '
              'from a fake load.',
          control: (_) => SizedBox(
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
          title: 'Error view',
          summary:
              'SyzygyErrorView shows a SyzygyError, and Retry only when trying '
              'again can help.',
          control: (show) => ValueListenableBuilder(
            valueListenable: demos.error,
            builder: (context, error, _) => error == null
                ? const Text('No error to show.')
                : SyzygyErrorView(
                    error: error,
                    retry: () {
                      demos.clearError();
                      show('Tried again, and it worked');
                    },
                  ),
          ),
          actions: [
            ShowcaseAction(
              'Can be retried',
              (_) => demos.showError(retryable: true),
            ),
            ShowcaseAction(
              'Cannot be retried',
              (_) => demos.showError(retryable: false),
            ),
          ],
        ),
        ShowcaseEntry(
          title: 'Forms',
          summary:
              'ValidatedFormField with ValidationRules, and '
              'validationMessages. The first message shows once the value '
              'changes, or on submit.',
          control: (_) => ValueListenableBuilder(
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
                decoration: const InputDecoration(border: OutlineInputBorder()),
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
          title: 'Dates',
          summary:
              'SyzygyDateFormatter in the chosen locale, in a DatePickerField, '
              'in FormattedDateText and with formatDate.',
          control: (show) => _Dates(demos: demos, show: show),
          actions: [
            ShowcaseAction('Short', (_) => demos.format(SyzygyDateStyle.short)),
            ShowcaseAction(
              'Medium',
              (_) => demos.format(SyzygyDateStyle.medium),
            ),
            ShowcaseAction('Time', (_) => demos.format(SyzygyDateStyle.time)),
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
            ShowcaseAction(
              'With formatDate',
              (_) => formatDate(
                context,
                SyzygyTimestamp(demos.date.value.millisecondsSinceEpoch),
                formatter: demos.formatter.value,
              ),
            ),
          ],
        ),
        ShowcaseEntry(
          title: 'Images',
          summary:
              'LazyImageView, with images from a server inside the app. '
              'Refused and failed loads show the fallback and record the host '
              'and reason.',
          control: (_) => ValueListenableBuilder(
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
            ShowcaseAction('Loaded', (_) => demos.showImage('ok.png')),
            ShowcaseAction('Refused', (_) => demos.showFileAddress()),
            ShowcaseAction('Failed', (_) => demos.showImage('no.png')),
            ShowcaseAction('Too large', (_) => demos.showImage('big.png')),
            ShowcaseAction(
              'Bad redirect',
              (_) => demos.showImage('elsewhere.png'),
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
              'PhoneInput with your own PhoneCountry list, grouped when you '
              'leave the field. formatPhoneNumber and normalizePhoneNumber do '
              'the same for text.',
          control: (show) => PhoneInput(
            label: 'Phone',
            countries: UiDemos.countries,
            onChanged: (value) => show(UiDemos.describePhone(value)),
          ),
          actions: [
            ShowcaseAction('Examples', (_) => demos.phoneTable()),
            ShowcaseAction('Normalize', (_) => demos.normalize()),
          ],
        ),
        ShowcaseEntry(
          title: 'Paged list',
          summary:
              'PagedList: thirty fake rows, ten at a time, loaded as you '
              'scroll.',
          control: (_) => SizedBox(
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
          title: 'Offline banner',
          summary:
              'ConnectivityBanner follows a detector and shows only while it '
              'reports disconnected. NetworkStatusBanner is told directly.',
          control: (show) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConnectivityBanner(provider: demos.detector),
              ConnectivityPicker(
                provider: demos.detector,
                onChanged: (state) => show(demos.report(state)),
              ),
              const NetworkStatusBanner(
                isOffline: true,
                position: NetworkBannerPosition.bottom,
                message: 'NetworkStatusBanner, always on here',
              ),
            ],
          ),
        ),
        ShowcaseEntry(
          title: 'Logging and tracking',
          summary:
              'Only the button with a trackingName is recorded, in memory. Its '
              'title is never used.',
          control: (_) => Wrap(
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
          title: 'Buttons',
          summary:
              'PrimaryButton, SecondaryButton, DestructiveButton, GhostButton, '
              'AppIconButton and AppFloatingActionButton.',
          control: (show) => ButtonsGallery(show: show),
        ),
        ShowcaseEntry(
          title: 'Inputs',
          summary: 'Every input, named by its label. Each reports its value.',
          control: (show) => InputsGallery(show: show),
        ),
        ShowcaseEntry(
          title: 'Feedback',
          summary:
              'ProgressBar, CircularProgress, LoadingView, InlineAlert, '
              'SkeletonView, ToastView, AppSnackbar, EmptyStateView, '
              'ErrorStateView and PullToRefresh.',
          control: (show) => FeedbackGallery(show: show),
        ),
        ShowcaseEntry(
          title: 'Display',
          summary:
              'StarRatingView, Avatar, AvatarGroup, CountBadge, Badge, Chip, '
              'CardView, StatsCard, SectionHeader, ListRow, DividerLine, '
              'Accordion, Timeline, PagerView, PageControl and '
              'ColorSwatchView.',
          control: (show) => DisplayGallery(show: show),
        ),
        ShowcaseEntry(
          title: 'Navigation',
          summary:
              'StepIndicator, SyzygyAppBar, AppBackButton, Breadcrumbs, TabBar, '
              'FloatingTabBar, SideMenu and NavigationTransitions.',
          control: (show) => NavigationGallery(show: show),
        ),
        ShowcaseEntry(
          title: 'Overlays',
          summary:
              'ConfirmDialog, ModalDialog, BottomSheet, ActionSheet, Popover '
              'and AppTooltip.',
          control: (show) => OverlaysGallery(show: show),
        ),
        ShowcaseEntry(
          title: 'Layout',
          summary:
              'FlowLayout, AdaptiveStack, StickyHeader, LabeledDivider, '
              'KeyboardAvoidingScrollView and SafeAreaWrapper.',
          control: (show) => LayoutGallery(show: show),
        ),
        ShowcaseEntry(
          title: 'Theme and tokens',
          summary:
              'SyzygyTheme with its colours, typography, spacing, radius, '
              'elevation and animation, SyzygyStrings, and the fixed App '
              'tokens. Only the panel changes.',
          control: (show) => ThemeGallery(show: show),
        ),
      ],
    );
  }
}

class _Dates extends StatelessWidget {
  const _Dates({required this.demos, required this.show});

  final UiDemos demos;
  final ValueChanged<String> show;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([demos.formatter, demos.date]),
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Dropdown<String>(
          label: 'Locale',
          value: demos.locale.value,
          options: UiDemos.locales.keys.toList(),
          onChanged: (name) async => show(await demos.chooseLocale(name)),
          optionTitle: (name) => name,
        ),
        DatePickerField(
          label: 'Date',
          date: demos.date.value,
          formatter: demos.formatter.value,
          style: SyzygyDateStyle.medium,
          onDateChange: (picked) => demos.date.value = picked,
        ),
        FormattedDateText(
          timestamp: SyzygyTimestamp(demos.date.value.millisecondsSinceEpoch),
          formatter: demos.formatter.value,
          style: SyzygyDateStyle.relative,
        ),
      ],
    ),
  );
}

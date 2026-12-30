import 'package:flutter/material.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../di/app_module.dart';
import '../showcase_entry.dart';
import 'counter.dart';
import 'event_demo.dart';
import 'network_demo.dart';
import 'stream_demo.dart';
import 'theme_demo.dart';
import 'token_refresh_demo.dart';

/// One small demo per feature that joins the layers. Everything runs inside the app, so it
/// works offline and needs no keys.
class TogetherScreen extends StatefulWidget {
  const TogetherScreen({super.key});

  @override
  State<TogetherScreen> createState() => _TogetherScreenState();
}

class _TogetherScreenState extends State<TogetherScreen> {
  final _network = NetworkDemo();
  final _refresh = TokenRefreshDemo();
  final _events = EventDemo(appContainer.resolve<EventBus>());
  final _counter = createCounterStore();
  final _stream = StreamDemo();
  final _theme = ThemeDemo();

  @override
  void dispose() {
    _network.dispose();
    _refresh.dispose();
    _events.dispose();
    _counter.dispose();
    _stream.dispose();
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ShowcasePage(
      title: 'Together',
      entries: [
        _networkSection(),
        _refreshSection(),
        _eventSection(),
        _stateSection(),
        _streamSection(),
        _themeSection(),
      ],
    );
  }

  ShowcaseEntry _networkSection() => ShowcaseEntry(
    title: 'Networking',
    summary: 'HttpNetworkClient against a fake server in the app.',
    control: (_) => _Live(
      listenable: _network,
      builder: (context) {
        final state = _network.state;
        final loading = state is NetworkLoading;
        return [
          switch (state) {
            NetworkIdle() => const Text('No request sent yet.'),
            NetworkLoading() => const Text('Loading...'),
            NetworkSuccess(:final message) => InlineAlert(
              message: message,
              variant: AlertVariant.success,
            ),
            NetworkFailure(:final message) => InlineAlert(
              message: message,
              variant: AlertVariant.error,
            ),
          },
          if (state is NetworkFailure)
            PrimaryButton(label: 'Retry', onPressed: _network.load)
          else
            PrimaryButton(
              label: 'Send request',
              isLoading: loading,
              onPressed: _network.load,
            ),
          SecondaryButton(
            label: 'Request with server error',
            onPressed: loading ? null : () => _network.load(serverError: true),
          ),
        ];
      },
    ),
  );

  ShowcaseEntry _refreshSection() => ShowcaseEntry(
    title: 'Token refresh',
    summary:
        'Concurrent requests share one refresh. Uses a sample token, not your '
        'session.',
    control: (_) => _Live(
      listenable: _refresh,
      builder: (context) {
        final result = _refresh.result;
        return [
          Text('Access token: ${_refresh.isExpired ? 'expired' : 'valid'}'),
          if (result != null)
            InlineAlert(
              message:
                  '${result.succeeded} of ${result.sent} requests succeeded. '
                  'Token refreshes: ${result.refreshes}.',
              variant: result.succeeded == result.sent
                  ? AlertVariant.success
                  : AlertVariant.error,
            ),
          SecondaryButton(
            label: 'Expire access token',
            onPressed: _refresh.isBusy ? null : _refresh.expireToken,
          ),
          PrimaryButton(
            label: 'Send ${TokenRefreshDemo.requestCount} requests',
            isLoading: _refresh.isBusy,
            onPressed: _refresh.sendRequests,
          ),
        ];
      },
    ),
  );

  ShowcaseEntry _eventSection() => ShowcaseEntry(
    title: 'Events',
    summary: 'Publish on the Core EventBus and see what the subscriber got.',
    control: (_) => _Live(
      listenable: _events,
      builder: (context) {
        final received = _events.received;
        return [
          Text(
            received.isEmpty
                ? 'Nothing received yet.'
                : 'Received ${received.length}. Latest: ${received.last}',
          ),
          PrimaryButton(label: 'Publish event', onPressed: _events.publish),
        ];
      },
    ),
  );

  ShowcaseEntry _stateSection() => ShowcaseEntry(
    title: 'State',
    summary: 'A Core StateStore drives this counter.',
    control: (_) => _Live(
      builder: (context) => [
        StreamBuilder<int>(
          stream: _counter.stream,
          builder: (context, _) => Text('Count: ${_counter.state}'),
        ),
        PrimaryButton(
          label: 'Increment',
          onPressed: () => _counter.dispatch(CounterAction.increment),
        ),
        SecondaryButton(
          label: 'Decrement',
          onPressed: () => _counter.dispatch(CounterAction.decrement),
        ),
        GhostButton(
          label: 'Reset',
          onPressed: () => _counter.dispatch(CounterAction.reset),
        ),
      ],
    ),
  );

  ShowcaseEntry _streamSection() => ShowcaseEntry(
    title: 'Streaming',
    summary: 'OpenAICompatibleProvider with a fake transport.',
    control: (_) => _Live(
      listenable: _stream,
      builder: (context) {
        final streaming = _stream.status == StreamStatus.streaming;
        return [
          Text(switch (_stream.status) {
            StreamStatus.idle => 'Ready.',
            StreamStatus.streaming => 'Streaming...',
            StreamStatus.done => 'Complete.',
            StreamStatus.cancelled => 'Cancelled.',
            StreamStatus.failed => 'The stream failed.',
          }),
          if (_stream.text.isNotEmpty) Text(_stream.text),
          PrimaryButton(
            label: 'Start stream',
            onPressed: streaming ? null : _stream.start,
          ),
          SecondaryButton(
            label: 'Cancel',
            onPressed: streaming ? _stream.cancel : null,
          ),
        ];
      },
    ),
  );

  ShowcaseEntry _themeSection() => ShowcaseEntry(
    title: 'Theme',
    summary:
        'SyzygyThemeProvider themes the panel below only. The app has its own '
        'setting under Settings.',
    control: (_) => _Live(
      listenable: _theme,
      builder: (context) => [
        SegmentedControl<ThemeMode>(
          options: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark],
          selection: _theme.mode,
          onChanged: (mode) => _theme.mode = mode,
          optionTitle: (mode) => switch (mode) {
            ThemeMode.system => 'System',
            ThemeMode.light => 'Light',
            ThemeMode.dark => 'Dark',
          },
        ),
        SegmentedControl<ThemePalette>(
          options: ThemePalette.values,
          selection: _theme.palette,
          onChanged: (palette) => _theme.palette = palette,
          optionTitle: (palette) => palette.label,
        ),
        SyzygyThemeProvider(
          theme: _theme.theme(
            SyzygyThemeProvider.of(context),
            appIsDark: Theme.of(context).brightness == Brightness.dark,
          ),
          child: const _ThemePreview(),
        ),
      ],
    ),
  );
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview();

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colors.background,
        border: Border.all(color: theme.colors.border),
        borderRadius: BorderRadius.circular(theme.radius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text(
            'Preview',
            style: theme.typography.headline.copyWith(
              color: theme.colors.onSurface,
            ),
          ),
          const InlineAlert(
            message: 'Colours come from the chosen theme.',
            variant: AlertVariant.info,
          ),
        ],
      ),
    );
  }
}

/// Controls that are built again when [listenable] changes.
class _Live extends StatelessWidget {
  const _Live({required this.builder, this.listenable});

  final Listenable? listenable;
  final List<Widget> Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: listenable ?? const AlwaysStoppedAnimation<double>(0),
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: builder(context),
    ),
  );
}

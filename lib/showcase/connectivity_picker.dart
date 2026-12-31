import 'package:flutter/material.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// Stands in for a real detector: what is chosen here is what it reports.
class ConnectivityPicker extends StatelessWidget {
  const ConnectivityPicker({
    super.key,
    required this.provider,
    required this.onChanged,
  });

  final ConnectivityProvider provider;
  final ValueChanged<ConnectivityState> onChanged;

  @override
  Widget build(BuildContext context) => StreamBuilder<ConnectivityState>(
    stream: provider.stateStream,
    initialData: provider.state,
    builder: (context, snapshot) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final state in ConnectivityState.values)
          RadioButtonInput<ConnectivityState>(
            label: state.name,
            value: state,
            groupValue: snapshot.data!,
            onChanged: onChanged,
          ),
      ],
    ),
  );
}

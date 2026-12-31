import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import 'gallery_heading.dart';

/// Every input. Each one reports its value.
class InputsGallery extends StatelessWidget {
  const InputsGallery({super.key, required this.show});

  final ValueChanged<String> show;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      const GalleryHeading('Choices'),
      _Choices(show: show),
      const GalleryHeading('Text'),
      _Texts(show: show),
      const GalleryHeading('Numbers'),
      _Numbers(show: show),
      const GalleryHeading('Codes and times'),
      _CodesAndTimes(show: show),
    ],
  );
}

class _Choices extends StatefulWidget {
  const _Choices({required this.show});

  final ValueChanged<String> show;

  @override
  State<_Choices> createState() => _ChoicesState();
}

class _ChoicesState extends State<_Choices> {
  static const _fruit = ['Apple', 'Banana', 'Cherry'];

  bool _on = false;
  bool _checked = false;
  String _size = 'Small';
  String _layout = 'List';
  Set<String> _days = {'Mon'};
  String? _picked;

  void _set(VoidCallback change, String result) {
    setState(change);
    widget.show(result);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      ToggleSwitch(
        label: 'Notifications',
        value: _on,
        onChanged: (on) =>
            _set(() => _on = on, 'ToggleSwitch: ${on ? 'on' : 'off'}'),
      ),
      CheckboxInput(
        label: 'I agree',
        value: _checked,
        onChanged: (value) =>
            _set(() => _checked = value, 'CheckboxInput: $value'),
      ),
      for (final size in const ['Small', 'Large'])
        RadioButtonInput<String>(
          label: size,
          value: size,
          groupValue: _size,
          onChanged: (value) =>
              _set(() => _size = value, 'RadioButtonInput: $value'),
        ),
      SegmentedControl<String>(
        options: const ['List', 'Grid'],
        selection: _layout,
        onChanged: (value) =>
            _set(() => _layout = value, 'SegmentedControl: $value'),
        optionTitle: (option) => option,
      ),
      SegmentedControl<String>.multiSelect(
        options: const ['Mon', 'Tue', 'Wed'],
        selections: _days,
        onSelectionsChanged: (value) =>
            _set(() => _days = value, 'Several days: ${value.join(', ')}'),
        optionTitle: (option) => option,
      ),
      Dropdown<String>(
        label: 'Dropdown',
        value: _picked,
        hintText: 'Choose a fruit',
        options: _fruit,
        onChanged: (value) => _set(() => _picked = value, 'Dropdown: $value'),
        optionTitle: (option) => option,
      ),
      Dropdown<String>(
        label: 'Dropdown with search',
        value: _picked,
        searchable: true,
        options: _fruit,
        onChanged: (value) => _set(() => _picked = value, 'Dropdown: $value'),
        optionTitle: (option) => option,
      ),
    ],
  );
}

class _Texts extends StatefulWidget {
  const _Texts({required this.show});

  final ValueChanged<String> show;

  @override
  State<_Texts> createState() => _TextsState();
}

class _TextsState extends State<_Texts> {
  String _name = '';
  String _password = '';
  List<String> _tags = const ['flutter'];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      TextInput(
        label: 'TextInput, 3 letters or more',
        hintText: 'Name',
        maxLength: 20,
        errorText: _name.isEmpty || _name.length > 2 ? null : 'Too short',
        onChanged: (value) {
          setState(() => _name = value);
          widget.show('TextInput: $value');
        },
      ),
      const TextInput(label: 'TextInput, disabled', enabled: false),
      TextArea(
        label: 'TextArea',
        hintText: 'Several lines',
        onChanged: (value) => widget.show('TextArea: ${value.length} letters'),
      ),
      SecureInput(
        label: 'SecureInput',
        // Only a sample: password managers must not offer to save it.
        autofillHints: null,
        onChanged: (value) => setState(() => _password = value),
      ),
      PasswordStrengthIndicator(password: _password),
      SearchInput(
        hintText: 'SearchInput',
        onSearchTextChanged: (value) => widget.show('SearchInput: $value'),
      ),
      TagInput(
        hintText: 'TagInput: add a tag',
        tags: _tags,
        onTagsChange: (value) {
          setState(() => _tags = value);
          widget.show('TagInput: ${value.join(', ')}');
        },
      ),
      AppFormField(
        label: 'AppFormField',
        helperText: 'A label, help and an error around any input',
        child: TextField(
          decoration: const InputDecoration(border: OutlineInputBorder()),
          onChanged: (value) => widget.show('AppFormField: $value'),
        ),
      ),
    ],
  );
}

class _Numbers extends StatefulWidget {
  const _Numbers({required this.show});

  final ValueChanged<String> show;

  @override
  State<_Numbers> createState() => _NumbersState();
}

class _NumbersState extends State<_Numbers> {
  double _volume = 0.4;
  int _quantity = 1;

  /// The parsers behind the input, for text from elsewhere.
  void _parse() {
    final comma = decimalSeparatorForLocale(const Locale('de'));
    final digits = currencyFractionDigits('EUR');
    final CurrencyInputValue parsed = parseCurrencyInput(
      '1234,567',
      decimalSeparator: comma,
      fractionDigits: digits,
    );
    final text = formatCurrencyValue(
      parsed.value ?? 0,
      decimalSeparator: comma,
      fractionDigits: digits,
    );
    widget.show('"1234,567" in German euros: $text');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      SliderInput(
        label: 'SliderInput',
        value: _volume,
        divisions: 10,
        valueLabel: (value) => '${(value * 100).round()}%',
        onChanged: (value) {
          setState(() => _volume = value);
          widget.show('SliderInput: ${(value * 100).round()}%');
        },
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: QuantityStepper(
          value: _quantity,
          min: 1,
          max: 5,
          onChanged: (value) {
            setState(() => _quantity = value);
            widget.show('QuantityStepper: $value');
          },
        ),
      ),
      CurrencyInput(
        label: 'CurrencyInput',
        value: 1250.5,
        currencyCode: 'USD',
        onChanged: (value) => widget.show('CurrencyInput: ${value ?? 'empty'}'),
      ),
      CurrencyInput(
        label: 'CurrencyInput, symbol after',
        currencySymbol: '€',
        symbolPosition: CurrencySymbolPosition.suffix,
        locale: const Locale('de'),
        onChanged: (value) => widget.show('CurrencyInput: ${value ?? 'empty'}'),
      ),
      SecondaryButton(label: 'Parse "1234,567"', onPressed: _parse),
    ],
  );
}

class _CodesAndTimes extends StatefulWidget {
  const _CodesAndTimes({required this.show});

  final ValueChanged<String> show;

  @override
  State<_CodesAndTimes> createState() => _CodesAndTimesState();
}

class _CodesAndTimesState extends State<_CodesAndTimes> {
  String _code = '';
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 30);
  DateTime _date = DateTime(2026, 3, 5);

  void _setCode(String code) {
    setState(() => _code = code);
    widget.show('OTPInput: $code');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      OTPInput(code: _code, onCodeChange: _setCode),
      SecondaryButton(
        label: 'Paste "12-34 56"',
        onPressed: () => _setCode(sanitizeOneTimeCode('12-34 56', 6)),
      ),
      TimePickerField(
        label: 'TimePickerField',
        time: _time,
        onTimeChange: (time) {
          setState(() => _time = time);
          widget.show('TimePickerField: ${time.format(context)}');
        },
      ),
      DatePickerField(
        label: 'DatePickerField',
        date: _date,
        onDateChange: (date) {
          setState(() => _date = date);
          widget.show(
            'DatePickerField: ${date.year}-${date.month}-${date.day}',
          );
        },
      ),
    ],
  );
}

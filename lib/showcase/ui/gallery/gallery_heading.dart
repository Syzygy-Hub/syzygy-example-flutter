import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// A heading in line with the controls below it.
class GalleryHeading extends StatelessWidget {
  const GalleryHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: SyzygyThemeProvider.of(context).typography.headline,
    ),
  );
}

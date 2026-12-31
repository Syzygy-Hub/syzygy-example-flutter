import 'package:flutter/material.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

/// A small [DateFormatting] on Flutter's [MaterialLocalizations]. The relative
/// wording is English only.
class ShowcaseDateFormatting implements DateFormatting {
  const ShowcaseDateFormatting(this.localizations, {this.use24Hour = false});

  final MaterialLocalizations localizations;
  final bool use24Hour;

  @override
  String format({
    required SyzygyTimestamp timestamp,
    required SyzygyDateStyle style,
    required SyzygyTimestamp now,
  }) {
    final date = timestamp.toDateTime();
    return switch (style) {
      SyzygyDateStyle.short => localizations.formatCompactDate(date),
      SyzygyDateStyle.medium => localizations.formatShortDate(date),
      SyzygyDateStyle.time => localizations.formatTimeOfDay(
        TimeOfDay.fromDateTime(date),
        alwaysUse24HourFormat: use24Hour,
      ),
      SyzygyDateStyle.relative => _relative(timestamp, now),
    };
  }

  String _relative(SyzygyTimestamp timestamp, SyzygyTimestamp now) {
    final difference = Duration(
      milliseconds:
          now.millisecondsSinceEpoch - timestamp.millisecondsSinceEpoch,
    );
    final size = difference.abs();
    if (size.inMinutes < 1) return 'just now';
    final (count, unit) = size.inHours < 1
        ? (size.inMinutes, 'minute')
        : size.inDays < 1
        ? (size.inHours, 'hour')
        : (size.inDays, 'day');
    final amount = '$count $unit${count == 1 ? '' : 's'}';
    return difference.isNegative ? 'in $amount' : '$amount ago';
  }
}

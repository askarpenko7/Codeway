import 'package:intl/intl.dart';

/// Shared date formatting utilities used across the app.
///
/// Uses the `intl` package for locale-aware formatting.
abstract class DateFormatter {
  /// Formats a [DateTime] as a locale-aware date string without time.
  ///
  /// Example: "20 Feb, 2026"
  static String dateOnly(DateTime date) {
    return DateFormat('d MMM, y').format(date);
  }

  /// Formats a [DateTime] as a locale-aware date + time string (no seconds).
  ///
  /// Uses the device locale to determine 12h/24h format:
  /// - 24h: "20 Feb, 2026 14:22"
  /// - 12h: "20 Feb, 2026 2:22 PM"
  static String dateAndTime(DateTime date) {
    final datePart = DateFormat('d MMM, y').format(date);
    final timePart = DateFormat.jm().format(date);
    return '$datePart $timePart';
  }
}

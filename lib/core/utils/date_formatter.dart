import 'package:intl/intl.dart';

/// Formats UTC ISO-8601 timestamps into local 12-hour clock strings for UI display.
class DateFormatter {
  DateFormatter._();

  static final DateFormat _local12HrFormat = DateFormat.yMMMd().add_jm();

  /// Converts an ISO-8601 UTC string to local time formatted in 12-hour clock.
  static String formatLocal12Hr(String? isoUtc) {
    if (isoUtc == null || isoUtc.trim().isEmpty) return '';
    final parsed = DateTime.tryParse(isoUtc);
    if (parsed == null) return '';
    return _local12HrFormat.format(parsed.toLocal());
  }

  /// Returns the current UTC timestamp in ISO-8601 format for DB storage.
  static String nowUtcIso() => DateTime.now().toUtc().toIso8601String();
}

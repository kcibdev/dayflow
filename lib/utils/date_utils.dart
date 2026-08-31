import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  static final DateFormat _dbFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _displayFormat = DateFormat('EEEE, MMM d');
  static final DateFormat _shortFormat = DateFormat('MMM d, yyyy');
  static final DateFormat _monthDayFormat = DateFormat('MMM d');
  static final DateFormat _weekdayShort = DateFormat('E');

  /// Converts DateTime to database date string "YYYY-MM-DD"
  static String toDbDate(DateTime dt) => _dbFormat.format(dt);

  /// Parses database date string "YYYY-MM-DD" to DateTime
  static DateTime fromDbDate(String str) {
    try {
      return _dbFormat.parse(str);
    } catch (_) {
      return DateTime.now();
    }
  }

  /// Formats date for top header, e.g. "Today, Aug 28" or "Friday, Aug 28"
  static String formatHeaderDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);

    if (target == today) {
      return 'Today, ${DateFormat('MMM d').format(dt)}';
    } else if (target == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${DateFormat('MMM d').format(dt)}';
    } else if (target == today.add(const Duration(days: 1))) {
      return 'Tomorrow, ${DateFormat('MMM d').format(dt)}';
    }
    return _displayFormat.format(dt);
  }

  /// Formats date for display in lists / history
  static String formatDisplayDate(String dbDate) {
    final dt = fromDbDate(dbDate);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);

    if (target == today) return 'Today';
    if (target == today.subtract(const Duration(days: 1))) return 'Yesterday';
    if (target == today.add(const Duration(days: 1))) return 'Tomorrow';

    return _shortFormat.format(dt);
  }

  /// Short weekday name, e.g. "Mon"
  static String formatWeekday(DateTime dt) => _weekdayShort.format(dt);

  /// Month and day, e.g. "Aug 28"
  static String formatMonthDay(DateTime dt) => _monthDayFormat.format(dt);

  /// Converts TimeOfDay to "HH:mm" (24h) string for db storage
  static String formatTimeOfDayTo24h(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Parses "HH:mm" to TimeOfDay
  static TimeOfDay? parseTimeOfDay(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return null;
    try {
      final parts = timeStr.split(':');
      if (parts.length >= 2) {
        return TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    } catch (_) {}
    return null;
  }

  /// Formats "HH:mm" string into user localized time like "9:00 AM"
  static String formatTimeDisplay(BuildContext context, String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return '';
    final tod = parseTimeOfDay(timeStr);
    if (tod == null) return timeStr;
    return tod.format(context);
  }

  /// Compares two "HH:mm" strings: returns negative if a < b, 0 if equal, positive if a > b
  static int compareTimeString(String? a, String? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return a.compareTo(b);
  }

  /// Returns 7 dates for the past week ending on [endDate] (defaults to today)
  static List<DateTime> getLast7Days([DateTime? endDate]) {
    final end = endDate ?? DateTime.now();
    final cleanEnd = DateTime(end.year, end.month, end.day);
    return List.generate(7, (i) => cleanEnd.subtract(Duration(days: 6 - i)));
  }
}

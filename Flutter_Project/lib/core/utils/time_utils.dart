import 'package:intl/intl.dart';
import '../../models/training_session.dart';

/// Canonical date/time parsing and formatting helpers so Home, Programs,
/// and Schedule always derive session times from a single source of truth.
class TimeUtils {
  TimeUtils._();

  static final RegExp _timePattern = RegExp(
    r'^\s*(\d{1,2}):(\d{2})(?:\s*([AaPp][Mm]))?\s*$',
  );

  /// Combines the calendar date from [baseDate] with the clock time described in
  /// [timeStr] (e.g. `'5:00 PM'`, `'17:00'`, `'11:15 AM'`).
  ///
  /// Falls back to [baseDate]'s hour/minute when [timeStr] is null or invalid.
  static DateTime parseTimeOnDate(DateTime baseDate, String? timeStr) {
    if (timeStr == null || timeStr.trim().isEmpty) {
      return baseDate;
    }
    final match = _timePattern.firstMatch(timeStr);
    if (match == null) {
      return baseDate;
    }

    var hour = int.tryParse(match.group(1)!) ?? baseDate.hour;
    final minute = (int.tryParse(match.group(2)!) ?? baseDate.minute).clamp(0, 59);
    final meridiem = match.group(3)?.toUpperCase();

    if (meridiem == 'PM' && hour < 12) {
      hour += 12;
    } else if (meridiem == 'AM' && hour == 12) {
      hour = 0;
    }
    hour = hour.clamp(0, 23);

    return DateTime(baseDate.year, baseDate.month, baseDate.day, hour, minute);
  }

  /// Formats a [DateTime] into 12-hour clock display (e.g. `5:00 PM`).
  static String formatTime(DateTime date) => DateFormat('h:mm a').format(date);

  /// Formats a [DateTime] range on the same day (e.g. `5:00 PM – 6:30 PM`).
  static String formatTimeRange(DateTime start, DateTime end) =>
      '${formatTime(start)} – ${formatTime(end)}';

  /// Formats a short weekday + date label (e.g. `Thu, Oct 29`).
  static String formatWeekdayDate(DateTime date) =>
      DateFormat('EEE, MMM d').format(date);

  /// Returns `Today`, `Tomorrow`, or `EEE, MMM d` for compact schedule cards.
  static String formatRelativeDayLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return DateFormat('EEE, MMM d').format(date);
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Returns Monday 00:00 of the week containing [date].
  static DateTime startOfWeek(DateTime date) {
    final midnight = DateTime(date.year, date.month, date.day);
    return midnight.subtract(Duration(days: midnight.weekday - DateTime.monday));
  }
}

extension TrainingSessionTimeExt on TrainingSession {
  /// Single source of truth for the session start timestamp, combining the
  /// session's calendar date with its canonical [startTime] string.
  DateTime get canonicalStartDateTime =>
      TimeUtils.parseTimeOnDate(sessionDate, startTime);

  /// Single source of truth for the session end timestamp, combining the
  /// session's calendar date with its canonical [endTime] string.
  DateTime get canonicalEndDateTime {
    final start = canonicalStartDateTime;
    final end = TimeUtils.parseTimeOnDate(sessionDate, endTime);
    return end.isAfter(start) ? end : start.add(const Duration(minutes: 90));
  }

  String get formattedStartTime =>
      TimeUtils.formatTime(canonicalStartDateTime);

  String get formattedEndTime =>
      TimeUtils.formatTime(canonicalEndDateTime);

  String get formattedTimeRange =>
      TimeUtils.formatTimeRange(canonicalStartDateTime, canonicalEndDateTime);

  String get formattedScheduleHeadline =>
      '${TimeUtils.formatRelativeDayLabel(canonicalStartDateTime)} • $formattedTimeRange';
}

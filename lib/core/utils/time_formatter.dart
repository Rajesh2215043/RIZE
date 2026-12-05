import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TimeFormatter {
  TimeFormatter._();

  static String formatTimeParts(int hour, int minute, {required bool use24Hour}) {
    if (use24Hour) {
      return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    }
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:${minute.toString().padLeft(2, '0')}';
  }

  static String formatPeriod(int hour) => hour >= 12 ? 'PM' : 'AM';

  static String formatPeriodLower(int hour) => hour >= 12 ? 'pm' : 'am';

  static String formatFullTime(int hour, int minute, {required bool use24Hour}) {
    final base = formatTimeParts(hour, minute, use24Hour: use24Hour);
    return use24Hour ? base : '$base ${formatPeriod(hour)}';
  }

  static String formatTimeOfDay(TimeOfDay time, {required bool use24Hour}) {
    return formatFullTime(time.hour, time.minute, use24Hour: use24Hour);
  }

  static String formatCountdown(Duration duration) {
    if (duration.isNegative) return 'in less than 1m';
    final totalMinutes = (duration.inSeconds / 60).ceil();
    final days = totalMinutes ~/ (24 * 60);
    final hours = (totalMinutes % (24 * 60)) ~/ 60;
    final minutes = totalMinutes % 60;

    if (days > 0) {
      return '${days}d ${hours}h ${minutes}m';
    }
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    if (minutes <= 0) {
      return 'less than 1m';
    }
    return '${minutes}m';
  }

  static String formatVerboseCountdown(Duration duration) {
    if (duration.isNegative || duration.inSeconds < 60) {
      return 'less than 1 minute';
    }
    final totalMinutes = (duration.inSeconds / 60).ceil();
    final days = totalMinutes ~/ (24 * 60);
    final hours = (totalMinutes % (24 * 60)) ~/ 60;
    final minutes = totalMinutes % 60;

    String plural(int v, String unit) => v == 1 ? '$v $unit' : '$v ${unit}s';

    if (days > 0) {
      if (hours == 0) return plural(days, 'day');
      return '${plural(days, 'day')} ${plural(hours, 'hour')}';
    }
    if (hours > 0) {
      if (minutes == 0) return plural(hours, 'hour');
      return '${plural(hours, 'hour')} ${plural(minutes, 'minute')}';
    }
    return plural(minutes, 'minute');
  }

  static String formatDateHeader(DateTime dt) {
    return DateFormat('EEEE, MMM d').format(dt);
  }

  static String formatRepeatDays(List<int> repeatDays) {
    if (repeatDays.isEmpty) return 'Once';
    final sorted = [...repeatDays]..sort();
    if (sorted.length == 7) return 'Every day';
    if (sorted.length == 5 &&
        sorted.contains(1) &&
        sorted.contains(2) &&
        sorted.contains(3) &&
        sorted.contains(4) &&
        sorted.contains(5)) {
      return 'Mon – Fri';
    }
    if (sorted.length == 2 && sorted.contains(6) && sorted.contains(7)) {
      return 'Weekends';
    }
    const labels = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    return sorted.map((d) => labels[d] ?? '').join(', ');
  }

  static String formatDurationSeconds(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return secs == 0 ? '${mins}m' : '${mins}m ${secs}s';
  }
}

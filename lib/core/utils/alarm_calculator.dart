import 'package:rize/data/models/alarm_model.dart';

class NextAlarmResult {
  final AlarmModel alarm;
  final DateTime triggerTime;

  const NextAlarmResult({required this.alarm, required this.triggerTime});

  Duration remainingFrom(DateTime now) => triggerTime.difference(now);
}

class AlarmCalculator {
  AlarmCalculator._();

  static DateTime? nextTriggerTime(
    AlarmModel alarm, {
    DateTime? now,
    bool ignoreSkip = false,
  }) {
    if (!alarm.isEnabled) return null;
    final ref = now ?? DateTime.now();

    if (alarm.repeatDays.isEmpty) {
      if (alarm.oneTimeDateMillis != null) {
        final base = DateTime.fromMillisecondsSinceEpoch(alarm.oneTimeDateMillis!);
        final scheduled = DateTime(
          base.year,
          base.month,
          base.day,
          alarm.hour,
          alarm.minute,
        );
        if (scheduled.isAfter(ref)) return scheduled;
      }
      var candidate = DateTime(ref.year, ref.month, ref.day, alarm.hour, alarm.minute);
      if (!candidate.isAfter(ref)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    final skipUntil = ignoreSkip ? null : alarm.skipUntilMillis;
    for (var offset = 0; offset <= 14; offset++) {
      final day = ref.add(Duration(days: offset));
      if (alarm.repeatDays.contains(day.weekday)) {
        final candidate = DateTime(day.year, day.month, day.day, alarm.hour, alarm.minute);
        if (candidate.isAfter(ref)) {
          if (skipUntil != null && candidate.millisecondsSinceEpoch <= skipUntil) {
            continue;
          }
          return candidate;
        }
      }
    }
    return null;
  }

  static NextAlarmResult? findSoonestAlarm(List<AlarmModel> alarms, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    NextAlarmResult? best;

    for (final alarm in alarms) {
      final trigger = nextTriggerTime(alarm, now: ref);
      if (trigger == null) continue;
      if (best == null || trigger.isBefore(best.triggerTime)) {
        best = NextAlarmResult(alarm: alarm, triggerTime: trigger);
      }
    }
    return best;
  }
}

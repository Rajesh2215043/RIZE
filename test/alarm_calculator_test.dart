import 'package:flutter_test/flutter_test.dart';
import 'package:rize/core/utils/alarm_calculator.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/challenge_config.dart';

void main() {
  group('AlarmCalculator', () {
    test('one-time alarm schedules today if future, tomorrow if past', () {
      final now = DateTime(2026, 12, 5, 8, 30); // Saturday 8:30 AM
      final futureAlarm = AlarmModel(
        id: 'a1',
        nativeId: 101,
        label: 'Morning',
        hour: 9,
        minute: 15,
        createdAtMillis: now.millisecondsSinceEpoch,
        updatedAtMillis: now.millisecondsSinceEpoch,
      );
      final pastAlarm = futureAlarm.copyWith(id: 'a2', hour: 6, minute: 0);

      expect(
        AlarmCalculator.nextTriggerTime(futureAlarm, now: now),
        DateTime(2026, 12, 5, 9, 15),
      );
      expect(
        AlarmCalculator.nextTriggerTime(pastAlarm, now: now),
        DateTime(2026, 12, 6, 6, 0),
      );
    });

    test('recurring weekday alarm skips weekend', () {
      final saturday = DateTime(2026, 12, 5, 8, 30); // Saturday (weekday 6)
      final weekdayAlarm = AlarmModel(
        id: 'w1',
        nativeId: 202,
        label: 'Work',
        hour: 6,
        minute: 0,
        repeatDays: const [1, 2, 3, 4, 5],
        createdAtMillis: saturday.millisecondsSinceEpoch,
        updatedAtMillis: saturday.millisecondsSinceEpoch,
      );

      final next = AlarmCalculator.nextTriggerTime(weekdayAlarm, now: saturday);
      expect(next, DateTime(2026, 12, 7, 6, 0)); // Monday
    });

    test('findSoonestAlarm ignores disabled alarms', () {
      final now = DateTime(2026, 12, 5, 5, 0);
      final disabled = AlarmModel(
        id: 'd1',
        nativeId: 1,
        label: 'Off',
        hour: 5,
        minute: 30,
        isEnabled: false,
        createdAtMillis: now.millisecondsSinceEpoch,
        updatedAtMillis: now.millisecondsSinceEpoch,
      );
      final active = disabled.copyWith(id: 'a1', hour: 7, minute: 0, isEnabled: true);

      final soonest = AlarmCalculator.findSoonestAlarm([disabled, active], now: now);
      expect(soonest?.alarm.id, 'a1');
      expect(soonest?.triggerTime, DateTime(2026, 12, 5, 7, 0));
    });
  });

  group('Model serialization & TimeFormatter', () {
    test('AlarmModel JSON roundtrip preserves multi-challenge configuration', () {
      final alarm = AlarmModel(
        id: 'x1',
        nativeId: 99,
        label: 'Morning Workout',
        hour: 6,
        minute: 0,
        repeatDays: const [1, 2, 3, 4, 5],
        soundId: 'digital_thunder',
        snoozeEnabled: false,
        challenges: const [
          ChallengeConfig(type: ChallengeType.math, difficulty: ChallengeDifficulty.hard, count: 3),
          ChallengeConfig(type: ChallengeType.typing, accuracyThreshold: 95, count: 1),
          ChallengeConfig(type: ChallengeType.memory, count: 5),
        ],
        createdAtMillis: 1000,
        updatedAtMillis: 2000,
      );

      final restored = AlarmModel.fromJson(alarm.toJson());
      expect(restored.label, 'Morning Workout');
      expect(restored.snoozeEnabled, isFalse);
      expect(restored.challenges.length, 3);
      expect(restored.challenges[1].accuracyThreshold, 95);
      expect(restored.challenges[2].count, 5);
    });

    test('TimeFormatter formats 12h and 24h cleanly', () {
      expect(TimeFormatter.formatFullTime(6, 5, use24Hour: false), '6:05 AM');
      expect(TimeFormatter.formatFullTime(18, 5, use24Hour: true), '18:05');
      expect(TimeFormatter.formatCountdown(const Duration(hours: 7, minutes: 25)), '7h 25m');
    });
  });
}

import 'dart:convert';

import 'package:rize/data/models/challenge_config.dart';

enum AlarmOutcomeStatus {
  completed('completed', 'Awake'),
  missed('missed', 'Missed'),
  emergencyStopped('emergency_stopped', 'Emergency Stop');

  final String id;
  final String label;
  const AlarmOutcomeStatus(this.id, this.label);

  static AlarmOutcomeStatus fromId(String id) {
    return AlarmOutcomeStatus.values.firstWhere(
      (e) => e.id == id,
      orElse: () => AlarmOutcomeStatus.completed,
    );
  }
}

class AlarmHistoryModel {
  final String id;
  final String alarmId;
  final String alarmLabel;
  final int scheduledTimeMillis;
  final int? dismissedTimeMillis;
  final List<ChallengeType> challengeTypes;
  final ChallengeDifficulty difficulty;
  final int snoozeCount;
  final int completionDurationSeconds;
  final AlarmOutcomeStatus status;
  final int routineCompletedCount;
  final int routineTotalCount;

  const AlarmHistoryModel({
    required this.id,
    required this.alarmId,
    required this.alarmLabel,
    required this.scheduledTimeMillis,
    this.dismissedTimeMillis,
    required this.challengeTypes,
    required this.difficulty,
    this.snoozeCount = 0,
    this.completionDurationSeconds = 0,
    required this.status,
    this.routineCompletedCount = 0,
    this.routineTotalCount = 0,
  });

  DateTime get scheduledTime => DateTime.fromMillisecondsSinceEpoch(scheduledTimeMillis);
  DateTime? get dismissedTime => dismissedTimeMillis != null
      ? DateTime.fromMillisecondsSinceEpoch(dismissedTimeMillis!)
      : null;

  AlarmHistoryModel copyWith({
    int? routineCompletedCount,
    int? routineTotalCount,
  }) {
    return AlarmHistoryModel(
      id: id,
      alarmId: alarmId,
      alarmLabel: alarmLabel,
      scheduledTimeMillis: scheduledTimeMillis,
      dismissedTimeMillis: dismissedTimeMillis,
      challengeTypes: challengeTypes,
      difficulty: difficulty,
      snoozeCount: snoozeCount,
      completionDurationSeconds: completionDurationSeconds,
      status: status,
      routineCompletedCount: routineCompletedCount ?? this.routineCompletedCount,
      routineTotalCount: routineTotalCount ?? this.routineTotalCount,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'alarm_id': alarmId,
      'alarm_label': alarmLabel,
      'scheduled_time_millis': scheduledTimeMillis,
      'dismissed_time_millis': dismissedTimeMillis,
      'challenge_types': jsonEncode(challengeTypes.map((e) => e.id).toList()),
      'difficulty': difficulty.id,
      'snooze_count': snoozeCount,
      'completion_duration_seconds': completionDurationSeconds,
      'status': status.id,
      'routine_completed_count': routineCompletedCount,
      'routine_total_count': routineTotalCount,
    };
  }

  factory AlarmHistoryModel.fromMap(Map<String, dynamic> map) {
    final decodedTypes = (jsonDecode(map['challenge_types'] as String? ?? '[]') as List<dynamic>)
        .map((e) => ChallengeType.fromId(e as String))
        .toList();

    return AlarmHistoryModel(
      id: map['id'] as String,
      alarmId: map['alarm_id'] as String,
      alarmLabel: map['alarm_label'] as String? ?? 'Alarm',
      scheduledTimeMillis: (map['scheduled_time_millis'] as num).toInt(),
      dismissedTimeMillis: (map['dismissed_time_millis'] as num?)?.toInt(),
      challengeTypes: decodedTypes,
      difficulty: ChallengeDifficulty.fromId(map['difficulty'] as String? ?? 'medium'),
      snoozeCount: (map['snooze_count'] as num?)?.toInt() ?? 0,
      completionDurationSeconds: (map['completion_duration_seconds'] as num?)?.toInt() ?? 0,
      status: AlarmOutcomeStatus.fromId(map['status'] as String? ?? 'completed'),
      routineCompletedCount: (map['routine_completed_count'] as num?)?.toInt() ?? 0,
      routineTotalCount: (map['routine_total_count'] as num?)?.toInt() ?? 0,
    );
  }
}

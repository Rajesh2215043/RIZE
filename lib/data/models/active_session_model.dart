import 'dart:convert';

import 'package:rize/data/models/challenge_config.dart';

class ActiveSessionModel {
  final String alarmId;
  final String alarmLabel;
  final int scheduledTimeMillis;
  final int triggeredAtMillis;
  final int snoozeCount;
  final int currentChallengeIndex;
  final List<ChallengeConfig> challenges;
  final Map<String, dynamic> currentChallengeProgress;
  final bool isSnoozed;
  final int? snoozedUntilMillis;
  final bool isTestSession;

  const ActiveSessionModel({
    required this.alarmId,
    required this.alarmLabel,
    required this.scheduledTimeMillis,
    required this.triggeredAtMillis,
    this.snoozeCount = 0,
    this.currentChallengeIndex = 0,
    required this.challenges,
    this.currentChallengeProgress = const {},
    this.isSnoozed = false,
    this.snoozedUntilMillis,
    this.isTestSession = false,
  });

  bool get isCompleted => currentChallengeIndex >= challenges.length;

  ChallengeConfig? get currentChallenge =>
      currentChallengeIndex < challenges.length ? challenges[currentChallengeIndex] : null;

  ActiveSessionModel copyWith({
    int? snoozeCount,
    int? currentChallengeIndex,
    List<ChallengeConfig>? challenges,
    Map<String, dynamic>? currentChallengeProgress,
    bool? isSnoozed,
    int? snoozedUntilMillis,
    bool clearSnoozedUntil = false,
  }) {
    return ActiveSessionModel(
      alarmId: alarmId,
      alarmLabel: alarmLabel,
      scheduledTimeMillis: scheduledTimeMillis,
      triggeredAtMillis: triggeredAtMillis,
      snoozeCount: snoozeCount ?? this.snoozeCount,
      currentChallengeIndex: currentChallengeIndex ?? this.currentChallengeIndex,
      challenges: challenges ?? this.challenges,
      currentChallengeProgress: currentChallengeProgress ?? this.currentChallengeProgress,
      isSnoozed: isSnoozed ?? this.isSnoozed,
      snoozedUntilMillis: clearSnoozedUntil ? null : (snoozedUntilMillis ?? this.snoozedUntilMillis),
      isTestSession: isTestSession,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'alarmId': alarmId,
      'alarmLabel': alarmLabel,
      'scheduledTimeMillis': scheduledTimeMillis,
      'triggeredAtMillis': triggeredAtMillis,
      'snoozeCount': snoozeCount,
      'currentChallengeIndex': currentChallengeIndex,
      'challenges': challenges.map((c) => c.toJson()).toList(),
      'currentChallengeProgress': currentChallengeProgress,
      'isSnoozed': isSnoozed,
      'snoozedUntilMillis': snoozedUntilMillis,
      'isTestSession': isTestSession,
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory ActiveSessionModel.fromJson(Map<String, dynamic> json) {
    final challenges = (json['challenges'] as List<dynamic>? ?? [])
        .map((e) => ChallengeConfig.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return ActiveSessionModel(
      alarmId: json['alarmId'] as String,
      alarmLabel: json['alarmLabel'] as String? ?? 'Alarm',
      scheduledTimeMillis: (json['scheduledTimeMillis'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      triggeredAtMillis: (json['triggeredAtMillis'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      snoozeCount: (json['snoozeCount'] as num?)?.toInt() ?? 0,
      currentChallengeIndex: (json['currentChallengeIndex'] as num?)?.toInt() ?? 0,
      challenges: challenges,
      currentChallengeProgress: Map<String, dynamic>.from(
        json['currentChallengeProgress'] as Map? ?? const {},
      ),
      isSnoozed: json['isSnoozed'] as bool? ?? false,
      snoozedUntilMillis: (json['snoozedUntilMillis'] as num?)?.toInt(),
      isTestSession: json['isTestSession'] as bool? ?? false,
    );
  }
}

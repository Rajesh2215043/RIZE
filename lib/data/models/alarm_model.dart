import 'dart:convert';

import 'package:rize/core/constants/sound_catalog.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/models/user_settings_model.dart';

class AlarmModel {
  final String id;
  final int nativeId;
  final String label;
  final int hour;
  final int minute;
  final List<int> repeatDays; // 1 = Monday ... 7 = Sunday
  final int? oneTimeDateMillis;
  final int? skipUntilMillis;
  final bool isEnabled;
  final bool isQuickNap;
  final String soundId;
  final String? customSoundUri;
  final String? customSoundName;
  final double volume;
  final bool vibrate;
  final VibrationPattern vibrationPattern;
  final bool gradualVolume;
  final List<ChallengeConfig> challenges;
  final bool randomizeChallengeOrder;
  final bool randomChallengeSelection;
  final bool snoozeEnabled;
  final int snoozeDurationMinutes;
  final int maxSnoozeCount;
  final bool challengeBeforeSnooze;
  final bool showMemoAfterAlarm;
  final String? memo;
  final List<String> routineChecklist;
  final int createdAtMillis;
  final int updatedAtMillis;

  const AlarmModel({
    required this.id,
    required this.nativeId,
    required this.label,
    required this.hour,
    required this.minute,
    this.repeatDays = const [],
    this.oneTimeDateMillis,
    this.skipUntilMillis,
    this.isEnabled = true,
    this.isQuickNap = false,
    this.soundId = SoundCatalog.defaultSoundId,
    this.customSoundUri,
    this.customSoundName,
    this.volume = 0.85,
    this.vibrate = true,
    this.vibrationPattern = VibrationPattern.pulse,
    this.gradualVolume = true,
    this.challenges = const [
      ChallengeConfig(
        type: ChallengeType.math,
        difficulty: ChallengeDifficulty.medium,
        count: 3,
      ),
    ],
    this.randomizeChallengeOrder = false,
    this.randomChallengeSelection = false,
    this.snoozeEnabled = true,
    this.snoozeDurationMinutes = 5,
    this.maxSnoozeCount = 2,
    this.challengeBeforeSnooze = false,
    this.showMemoAfterAlarm = false,
    this.memo,
    this.routineChecklist = const [],
    required this.createdAtMillis,
    required this.updatedAtMillis,
  });

  bool get isOneTime => repeatDays.isEmpty;

  bool isSkippingNext([DateTime? now]) {
    if (repeatDays.isEmpty || skipUntilMillis == null || !isEnabled) {
      return false;
    }
    final refMillis = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return skipUntilMillis! > refMillis;
  }

  ChallengeDifficulty get primaryDifficulty {
    if (challenges.isEmpty) return ChallengeDifficulty.medium;
    return challenges.first.difficulty;
  }

  AlarmModel copyWith({
    String? id,
    int? nativeId,
    String? label,
    int? hour,
    int? minute,
    List<int>? repeatDays,
    int? oneTimeDateMillis,
    bool clearOneTimeDate = false,
    int? skipUntilMillis,
    bool clearSkipUntil = false,
    bool? isEnabled,
    bool? isQuickNap,
    String? soundId,
    String? customSoundUri,
    String? customSoundName,
    bool clearCustomSound = false,
    double? volume,
    bool? vibrate,
    VibrationPattern? vibrationPattern,
    bool? gradualVolume,
    List<ChallengeConfig>? challenges,
    bool? randomizeChallengeOrder,
    bool? randomChallengeSelection,
    bool? snoozeEnabled,
    int? snoozeDurationMinutes,
    int? maxSnoozeCount,
    bool? challengeBeforeSnooze,
    bool? showMemoAfterAlarm,
    String? memo,
    List<String>? routineChecklist,
    int? createdAtMillis,
    int? updatedAtMillis,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      nativeId: nativeId ?? this.nativeId,
      label: label ?? this.label,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      repeatDays: repeatDays ?? this.repeatDays,
      oneTimeDateMillis: clearOneTimeDate
          ? null
          : (oneTimeDateMillis ?? this.oneTimeDateMillis),
      skipUntilMillis: clearSkipUntil
          ? null
          : (skipUntilMillis ?? this.skipUntilMillis),
      isEnabled: isEnabled ?? this.isEnabled,
      isQuickNap: isQuickNap ?? this.isQuickNap,
      soundId: soundId ?? this.soundId,
      customSoundUri:
          clearCustomSound ? null : (customSoundUri ?? this.customSoundUri),
      customSoundName:
          clearCustomSound ? null : (customSoundName ?? this.customSoundName),
      volume: volume ?? this.volume,
      vibrate: vibrate ?? this.vibrate,
      vibrationPattern: vibrationPattern ?? this.vibrationPattern,
      gradualVolume: gradualVolume ?? this.gradualVolume,
      challenges: challenges ?? this.challenges,
      randomizeChallengeOrder:
          randomizeChallengeOrder ?? this.randomizeChallengeOrder,
      randomChallengeSelection:
          randomChallengeSelection ?? this.randomChallengeSelection,
      snoozeEnabled: snoozeEnabled ?? this.snoozeEnabled,
      snoozeDurationMinutes:
          snoozeDurationMinutes ?? this.snoozeDurationMinutes,
      maxSnoozeCount: maxSnoozeCount ?? this.maxSnoozeCount,
      challengeBeforeSnooze:
          challengeBeforeSnooze ?? this.challengeBeforeSnooze,
      showMemoAfterAlarm: showMemoAfterAlarm ?? this.showMemoAfterAlarm,
      memo: memo ?? this.memo,
      routineChecklist: routineChecklist ?? this.routineChecklist,
      createdAtMillis: createdAtMillis ?? this.createdAtMillis,
      updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nativeId': nativeId,
      'label': label,
      'hour': hour,
      'minute': minute,
      'repeatDays': repeatDays,
      'oneTimeDateMillis': oneTimeDateMillis,
      'skipUntilMillis': skipUntilMillis,
      'isEnabled': isEnabled,
      'isQuickNap': isQuickNap,
      'soundId': soundId,
      'customSoundUri': customSoundUri,
      'customSoundName': customSoundName,
      'volume': volume,
      'vibrate': vibrate,
      'vibrationPattern': vibrationPattern.id,
      'gradualVolume': gradualVolume,
      'challenges': challenges.map((c) => c.toJson()).toList(),
      'randomizeChallengeOrder': randomizeChallengeOrder,
      'randomChallengeSelection': randomChallengeSelection,
      'snoozeEnabled': snoozeEnabled,
      'snoozeDurationMinutes': snoozeDurationMinutes,
      'maxSnoozeCount': maxSnoozeCount,
      'challengeBeforeSnooze': challengeBeforeSnooze,
      'showMemoAfterAlarm': showMemoAfterAlarm,
      'memo': memo,
      'routineChecklist': routineChecklist,
      'createdAtMillis': createdAtMillis,
      'updatedAtMillis': updatedAtMillis,
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory AlarmModel.fromJson(Map<String, dynamic> json) {
    final rawChallenges = (json['challenges'] as List<dynamic>? ?? []);
    final parsedChallenges = rawChallenges
        .map(
            (e) => ChallengeConfig.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return AlarmModel(
      id: json['id'] as String,
      nativeId: (json['nativeId'] as num?)?.toInt() ?? json['id'].hashCode.abs(),
      label: json['label'] as String? ?? 'Wake Up',
      hour: (json['hour'] as num?)?.toInt() ?? 7,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      repeatDays: (json['repeatDays'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toInt())
          .toList(),
      oneTimeDateMillis: (json['oneTimeDateMillis'] as num?)?.toInt(),
      skipUntilMillis: (json['skipUntilMillis'] as num?)?.toInt(),
      isEnabled: json['isEnabled'] as bool? ?? true,
      isQuickNap: json['isQuickNap'] as bool? ?? false,
      soundId: json['soundId'] as String? ?? SoundCatalog.defaultSoundId,
      customSoundUri: json['customSoundUri'] as String?,
      customSoundName: json['customSoundName'] as String?,
      volume: (json['volume'] as num?)?.toDouble() ?? 0.85,
      vibrate: json['vibrate'] as bool? ?? true,
      vibrationPattern: VibrationPattern.fromId(
        json['vibrationPattern'] as String? ?? 'pulse',
      ),
      gradualVolume: json['gradualVolume'] as bool? ?? true,
      challenges: parsedChallenges.isEmpty
          ? const [ChallengeConfig(type: ChallengeType.math, count: 3)]
          : parsedChallenges,
      randomizeChallengeOrder:
          json['randomizeChallengeOrder'] as bool? ?? false,
      randomChallengeSelection:
          json['randomChallengeSelection'] as bool? ?? false,
      snoozeEnabled: json['snoozeEnabled'] as bool? ?? true,
      snoozeDurationMinutes:
          (json['snoozeDurationMinutes'] as num?)?.toInt() ?? 5,
      maxSnoozeCount: (json['maxSnoozeCount'] as num?)?.toInt() ?? 2,
      challengeBeforeSnooze: json['challengeBeforeSnooze'] as bool? ?? false,
      showMemoAfterAlarm: json['showMemoAfterAlarm'] as bool? ?? false,
      memo: json['memo'] as String?,
      routineChecklist: (json['routineChecklist'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .where((s) => s.trim().isNotEmpty)
          .toList(),
      createdAtMillis: (json['createdAtMillis'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      updatedAtMillis: (json['updatedAtMillis'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }
}

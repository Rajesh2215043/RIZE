import 'package:flutter/material.dart';
import 'package:rize/core/constants/sound_catalog.dart';
import 'package:rize/data/models/challenge_config.dart';

enum AppThemePreference {
  dark('dark', 'OLED Dark'),
  light('light', 'Light'),
  system('system', 'System');

  final String id;
  final String label;
  const AppThemePreference(this.id, this.label);

  ThemeMode get themeMode => switch (this) {
        AppThemePreference.dark => ThemeMode.dark,
        AppThemePreference.light => ThemeMode.light,
        AppThemePreference.system => ThemeMode.system,
      };

  static AppThemePreference fromId(String id) {
    return AppThemePreference.values.firstWhere(
      (e) => e.id == id,
      orElse: () => AppThemePreference.dark,
    );
  }
}

enum AccentColorOption {
  gold('gold', 'Solar Gold', Color(0xFFFFD600), Color(0xFFFACC15)),
  pearl('pearl', 'Pure White', Color(0xFFFFFFFF), Color(0xFFE4E4E7)),
  silver('silver', 'Mist Silver', Color(0xFFD4D4D8), Color(0xFFA1A1AA)),
  ice('ice', 'Cool Slate', Color(0xFFCBD5E1), Color(0xFF94A3B8)),
  sage('sage', 'Soft Sage', Color(0xFF86EFAC), Color(0xFF4ADE80)),
  violet('violet', 'Soft Lavender', Color(0xFFC4B5FD), Color(0xFFA78BFA));

  final String id;
  final String label;
  final Color primary;
  final Color secondary;
  const AccentColorOption(this.id, this.label, this.primary, this.secondary);

  static AccentColorOption fromId(String id) {
    return AccentColorOption.values.firstWhere(
      (e) => e.id == id,
      orElse: () => AccentColorOption.gold,
    );
  }
}

enum VibrationPattern {
  shortPattern('short', 'Short'),
  medium('medium', 'Medium'),
  pulse('pulse', 'Basic'),
  heartbeat('heartbeat', 'Heartbeat'),
  ticktock('ticktock', 'Ticktock'),
  waltz('waltz', 'Waltz'),
  zigzigzig('zigzigzig', 'Zig-Zig-Zig'),
  offbeat('offbeat', 'Offbeat'),
  spinning('spinning', 'Spinning'),
  siren('siren', 'Siren'),
  telephone('telephone', 'Telephone'),
  rapid('rapid', 'Urgent Rapid'),
  gentle('gentle', 'Gentle Wave');

  final String id;
  final String label;
  const VibrationPattern(this.id, this.label);

  static VibrationPattern fromId(String id) {
    return VibrationPattern.values.firstWhere(
      (e) => e.id == id,
      orElse: () => VibrationPattern.pulse,
    );
  }
}

enum EmergencyStopMode {
  hold3s('hold3s', 'Hold 3 seconds'),
  hold15s('hold15s', 'Hold 15 seconds'),
  shake50('shake50', '50 vigorous shakes'),
  disabled('disabled', 'Disabled (Strict)');

  final String id;
  final String label;
  const EmergencyStopMode(this.id, this.label);

  static EmergencyStopMode fromId(String id) {
    return EmergencyStopMode.values.firstWhere(
      (e) => e.id == id,
      orElse: () => EmergencyStopMode.hold3s,
    );
  }
}

class UserSettingsModel {
  final AppThemePreference themePreference;
  final AccentColorOption accentColor;
  final bool use24HourFormat;
  final String defaultSoundId;
  final double defaultVolume;
  final bool defaultVibrate;
  final VibrationPattern defaultVibrationPattern;
  final bool defaultGradualVolume;
  final bool defaultSnoozeEnabled;
  final int defaultSnoozeDurationMinutes;
  final ChallengeType defaultChallengeType;
  final ChallengeDifficulty defaultDifficulty;
  final int defaultChallengeCount;
  final int defaultTypingAccuracy;
  final int defaultMemoryComplexity;
  final bool defaultRandomChallenge;
  final bool playAlarmDuringChallenges;
  final bool useChallengeSoundEffects;
  final int challengeTimeLimitSeconds;
  final bool useBuiltInSpeaker;
  final bool enforceVolumeFloor;
  final int minVolumeFloorPercent;
  final bool postWakeCheckEnabled;
  final int postWakeCheckDelayMinutes;
  final EmergencyStopMode emergencyStopMode;
  final bool bedtimeReminderEnabled;
  final int targetWakeHour;
  final int targetWakeMinute;
  final int targetSleepDurationMinutes;
  final bool morningRoutineReminderEnabled;
  final bool onboardingCompleted;

  const UserSettingsModel({
    this.themePreference = AppThemePreference.dark,
    this.accentColor = AccentColorOption.gold,
    this.use24HourFormat = false,
    this.defaultSoundId = SoundCatalog.defaultSoundId,
    this.defaultVolume = 0.85,
    this.defaultVibrate = true,
    this.defaultVibrationPattern = VibrationPattern.pulse,
    this.defaultGradualVolume = true,
    this.defaultSnoozeEnabled = true,
    this.defaultSnoozeDurationMinutes = 5,
    this.defaultChallengeType = ChallengeType.math,
    this.defaultDifficulty = ChallengeDifficulty.medium,
    this.defaultChallengeCount = 3,
    this.defaultTypingAccuracy = 90,
    this.defaultMemoryComplexity = 4,
    this.defaultRandomChallenge = false,
    this.playAlarmDuringChallenges = true,
    this.useChallengeSoundEffects = true,
    this.challengeTimeLimitSeconds = 60,
    this.useBuiltInSpeaker = true,
    this.enforceVolumeFloor = true,
    this.minVolumeFloorPercent = 60,
    this.postWakeCheckEnabled = true,
    this.postWakeCheckDelayMinutes = 4,
    this.emergencyStopMode = EmergencyStopMode.hold3s,
    this.bedtimeReminderEnabled = false,
    this.targetWakeHour = 6,
    this.targetWakeMinute = 0,
    this.targetSleepDurationMinutes = 480,
    this.morningRoutineReminderEnabled = false,
    this.onboardingCompleted = false,
  });

  TimeOfDay get suggestedBedtime {
    final wakeMinutes = targetWakeHour * 60 + targetWakeMinute;
    var bedMinutes = wakeMinutes - targetSleepDurationMinutes;
    while (bedMinutes < 0) {
      bedMinutes += 24 * 60;
    }
    return TimeOfDay(hour: (bedMinutes ~/ 60) % 24, minute: bedMinutes % 60);
  }

  Map<String, dynamic> toNativeSettingsMap() {
    return {
      'use24HourFormat': use24HourFormat,
      'useBuiltInSpeaker': useBuiltInSpeaker,
      'enforceVolumeFloor': enforceVolumeFloor,
      'minVolumeFloorPercent': minVolumeFloorPercent,
      'postWakeCheckEnabled': postWakeCheckEnabled,
      'postWakeCheckDelayMinutes': postWakeCheckDelayMinutes,
      'playAlarmDuringChallenges': playAlarmDuringChallenges,
      'useChallengeSoundEffects': useChallengeSoundEffects,
      'challengeTimeLimitSeconds': challengeTimeLimitSeconds,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'themePreference': themePreference.id,
      'accentColor': accentColor.id,
      'use24HourFormat': use24HourFormat,
      'defaultSoundId': defaultSoundId,
      'defaultVolume': defaultVolume,
      'defaultVibrate': defaultVibrate,
      'defaultVibrationPattern': defaultVibrationPattern.id,
      'defaultGradualVolume': defaultGradualVolume,
      'defaultSnoozeEnabled': defaultSnoozeEnabled,
      'defaultSnoozeDurationMinutes': defaultSnoozeDurationMinutes,
      'defaultChallengeType': defaultChallengeType.id,
      'defaultDifficulty': defaultDifficulty.id,
      'defaultChallengeCount': defaultChallengeCount,
      'defaultTypingAccuracy': defaultTypingAccuracy,
      'defaultMemoryComplexity': defaultMemoryComplexity,
      'defaultRandomChallenge': defaultRandomChallenge,
      'playAlarmDuringChallenges': playAlarmDuringChallenges,
      'useChallengeSoundEffects': useChallengeSoundEffects,
      'challengeTimeLimitSeconds': challengeTimeLimitSeconds,
      'useBuiltInSpeaker': useBuiltInSpeaker,
      'enforceVolumeFloor': enforceVolumeFloor,
      'minVolumeFloorPercent': minVolumeFloorPercent,
      'postWakeCheckEnabled': postWakeCheckEnabled,
      'postWakeCheckDelayMinutes': postWakeCheckDelayMinutes,
      'emergencyStopMode': emergencyStopMode.id,
      'bedtimeReminderEnabled': bedtimeReminderEnabled,
      'targetWakeHour': targetWakeHour,
      'targetWakeMinute': targetWakeMinute,
      'targetSleepDurationMinutes': targetSleepDurationMinutes,
      'morningRoutineReminderEnabled': morningRoutineReminderEnabled,
      'onboardingCompleted': onboardingCompleted,
    };
  }

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) {
    return UserSettingsModel(
      themePreference: AppThemePreference.fromId(
        json['themePreference'] as String? ?? 'dark',
      ),
      accentColor: AccentColorOption.fromId(
        json['accentColor'] as String? ?? 'gold',
      ),
      use24HourFormat: json['use24HourFormat'] as bool? ?? false,
      defaultSoundId:
          json['defaultSoundId'] as String? ?? SoundCatalog.defaultSoundId,
      defaultVolume: (json['defaultVolume'] as num?)?.toDouble() ?? 0.85,
      defaultVibrate: json['defaultVibrate'] as bool? ?? true,
      defaultVibrationPattern: VibrationPattern.fromId(
        json['defaultVibrationPattern'] as String? ?? 'pulse',
      ),
      defaultGradualVolume: json['defaultGradualVolume'] as bool? ?? true,
      defaultSnoozeEnabled: json['defaultSnoozeEnabled'] as bool? ?? true,
      defaultSnoozeDurationMinutes:
          (json['defaultSnoozeDurationMinutes'] as num?)?.toInt() ?? 5,
      defaultChallengeType: ChallengeType.fromId(
        json['defaultChallengeType'] as String? ?? 'math',
      ),
      defaultDifficulty: ChallengeDifficulty.fromId(
        json['defaultDifficulty'] as String? ?? 'medium',
      ),
      defaultChallengeCount:
          (json['defaultChallengeCount'] as num?)?.toInt() ?? 3,
      defaultTypingAccuracy:
          (json['defaultTypingAccuracy'] as num?)?.toInt() ?? 90,
      defaultMemoryComplexity:
          (json['defaultMemoryComplexity'] as num?)?.toInt() ?? 4,
      defaultRandomChallenge:
          json['defaultRandomChallenge'] as bool? ?? false,
      playAlarmDuringChallenges:
          json['playAlarmDuringChallenges'] as bool? ?? true,
      useChallengeSoundEffects:
          json['useChallengeSoundEffects'] as bool? ?? true,
      challengeTimeLimitSeconds:
          (json['challengeTimeLimitSeconds'] as num?)?.toInt() ?? 60,
      useBuiltInSpeaker: json['useBuiltInSpeaker'] as bool? ?? true,
      enforceVolumeFloor: json['enforceVolumeFloor'] as bool? ?? true,
      minVolumeFloorPercent:
          (json['minVolumeFloorPercent'] as num?)?.toInt() ?? 60,
      postWakeCheckEnabled: json['postWakeCheckEnabled'] as bool? ?? true,
      postWakeCheckDelayMinutes:
          (json['postWakeCheckDelayMinutes'] as num?)?.toInt() ?? 4,
      emergencyStopMode: EmergencyStopMode.fromId(
        json['emergencyStopMode'] as String? ?? 'hold3s',
      ),
      bedtimeReminderEnabled:
          json['bedtimeReminderEnabled'] as bool? ?? false,
      targetWakeHour: (json['targetWakeHour'] as num?)?.toInt() ?? 6,
      targetWakeMinute: (json['targetWakeMinute'] as num?)?.toInt() ?? 0,
      targetSleepDurationMinutes:
          (json['targetSleepDurationMinutes'] as num?)?.toInt() ?? 480,
      morningRoutineReminderEnabled:
          json['morningRoutineReminderEnabled'] as bool? ?? false,
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? true,
    );
  }

  UserSettingsModel copyWith({
    AppThemePreference? themePreference,
    AccentColorOption? accentColor,
    bool? use24HourFormat,
    String? defaultSoundId,
    double? defaultVolume,
    bool? defaultVibrate,
    VibrationPattern? defaultVibrationPattern,
    bool? defaultGradualVolume,
    bool? defaultSnoozeEnabled,
    int? defaultSnoozeDurationMinutes,
    ChallengeType? defaultChallengeType,
    ChallengeDifficulty? defaultDifficulty,
    int? defaultChallengeCount,
    int? defaultTypingAccuracy,
    int? defaultMemoryComplexity,
    bool? defaultRandomChallenge,
    bool? playAlarmDuringChallenges,
    bool? useChallengeSoundEffects,
    int? challengeTimeLimitSeconds,
    bool? useBuiltInSpeaker,
    bool? enforceVolumeFloor,
    int? minVolumeFloorPercent,
    bool? postWakeCheckEnabled,
    int? postWakeCheckDelayMinutes,
    EmergencyStopMode? emergencyStopMode,
    bool? bedtimeReminderEnabled,
    int? targetWakeHour,
    int? targetWakeMinute,
    int? targetSleepDurationMinutes,
    bool? morningRoutineReminderEnabled,
    bool? onboardingCompleted,
  }) {
    return UserSettingsModel(
      themePreference: themePreference ?? this.themePreference,
      accentColor: accentColor ?? this.accentColor,
      use24HourFormat: use24HourFormat ?? this.use24HourFormat,
      defaultSoundId: defaultSoundId ?? this.defaultSoundId,
      defaultVolume: defaultVolume ?? this.defaultVolume,
      defaultVibrate: defaultVibrate ?? this.defaultVibrate,
      defaultVibrationPattern:
          defaultVibrationPattern ?? this.defaultVibrationPattern,
      defaultGradualVolume: defaultGradualVolume ?? this.defaultGradualVolume,
      defaultSnoozeEnabled: defaultSnoozeEnabled ?? this.defaultSnoozeEnabled,
      defaultSnoozeDurationMinutes:
          defaultSnoozeDurationMinutes ?? this.defaultSnoozeDurationMinutes,
      defaultChallengeType: defaultChallengeType ?? this.defaultChallengeType,
      defaultDifficulty: defaultDifficulty ?? this.defaultDifficulty,
      defaultChallengeCount:
          defaultChallengeCount ?? this.defaultChallengeCount,
      defaultTypingAccuracy:
          defaultTypingAccuracy ?? this.defaultTypingAccuracy,
      defaultMemoryComplexity:
          defaultMemoryComplexity ?? this.defaultMemoryComplexity,
      defaultRandomChallenge:
          defaultRandomChallenge ?? this.defaultRandomChallenge,
      playAlarmDuringChallenges:
          playAlarmDuringChallenges ?? this.playAlarmDuringChallenges,
      useChallengeSoundEffects:
          useChallengeSoundEffects ?? this.useChallengeSoundEffects,
      challengeTimeLimitSeconds:
          challengeTimeLimitSeconds ?? this.challengeTimeLimitSeconds,
      useBuiltInSpeaker: useBuiltInSpeaker ?? this.useBuiltInSpeaker,
      enforceVolumeFloor: enforceVolumeFloor ?? this.enforceVolumeFloor,
      minVolumeFloorPercent:
          minVolumeFloorPercent ?? this.minVolumeFloorPercent,
      postWakeCheckEnabled: postWakeCheckEnabled ?? this.postWakeCheckEnabled,
      postWakeCheckDelayMinutes:
          postWakeCheckDelayMinutes ?? this.postWakeCheckDelayMinutes,
      emergencyStopMode: emergencyStopMode ?? this.emergencyStopMode,
      bedtimeReminderEnabled:
          bedtimeReminderEnabled ?? this.bedtimeReminderEnabled,
      targetWakeHour: targetWakeHour ?? this.targetWakeHour,
      targetWakeMinute: targetWakeMinute ?? this.targetWakeMinute,
      targetSleepDurationMinutes:
          targetSleepDurationMinutes ?? this.targetSleepDurationMinutes,
      morningRoutineReminderEnabled:
          morningRoutineReminderEnabled ?? this.morningRoutineReminderEnabled,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}

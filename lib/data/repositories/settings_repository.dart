import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/core/constants/sound_catalog.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/models/user_settings_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

final settingsProvider =
    NotifierProvider<SettingsNotifier, UserSettingsModel>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<UserSettingsModel> {
  static const _kTheme = 'theme_preference';
  static const _kAccent = 'accent_color';
  static const _kUiSchema = 'ui_gold_schema_v3';
  static const _kUse24Hour = 'use_24_hour';
  static const _kSoundId = 'default_sound_id';
  static const _kVolume = 'default_volume';
  static const _kVibrate = 'default_vibrate';
  static const _kVibrationPattern = 'default_vibration_pattern';
  static const _kGradual = 'default_gradual_volume';
  static const _kSnoozeEnabled = 'default_snooze_enabled';
  static const _kSnooze = 'default_snooze_duration';
  static const _kDefaultChallenge = 'default_challenge_type';
  static const _kDifficulty = 'default_difficulty';
  static const _kChallengeCount = 'default_challenge_count';
  static const _kTypingAcc = 'default_typing_accuracy';
  static const _kMemoryComp = 'default_memory_complexity';
  static const _kRandomChallenge = 'default_random_challenge';
  static const _kPlayDuringChallenges = 'play_alarm_during_challenges';
  static const _kUseChallengeEffects = 'use_challenge_sound_effects';
  static const _kChallengeTimeLimit = 'challenge_time_limit_seconds';
  static const _kUseBuiltInSpeaker = 'use_built_in_speaker';
  static const _kEnforceVolumeFloor = 'enforce_volume_floor';
  static const _kMinVolumeFloorPercent = 'min_volume_floor_percent';
  static const _kPostWakeEnabled = 'post_wake_check_enabled';
  static const _kPostWakeDelayMin = 'post_wake_check_delay_minutes';
  static const _kEmergencyStopMode = 'emergency_stop_mode';
  static const _kBedtimeEnabled = 'bedtime_enabled';
  static const _kWakeHour = 'target_wake_hour';
  static const _kWakeMinute = 'target_wake_minute';
  static const _kSleepMinutes = 'target_sleep_minutes';
  static const _kMorningRoutine = 'morning_routine_enabled';
  static const _kOnboarding = 'onboarding_completed';

  @override
  UserSettingsModel build() {
    Future.microtask(_load);
    return const UserSettingsModel();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    var accentId = prefs.getString(_kAccent) ?? 'gold';
    if (prefs.getBool(_kUiSchema) != true) {
      accentId = 'gold';
      await prefs.setString(_kAccent, 'gold');
      await prefs.setBool(_kUiSchema, true);
    }

    final loaded = UserSettingsModel(
      themePreference:
          AppThemePreference.fromId(prefs.getString(_kTheme) ?? 'dark'),
      accentColor: AccentColorOption.fromId(accentId),
      use24HourFormat: prefs.getBool(_kUse24Hour) ?? false,
      defaultSoundId: prefs.getString(_kSoundId) ?? SoundCatalog.defaultSoundId,
      defaultVolume: prefs.getDouble(_kVolume) ?? 0.85,
      defaultVibrate: prefs.getBool(_kVibrate) ?? true,
      defaultVibrationPattern: VibrationPattern.fromId(
        prefs.getString(_kVibrationPattern) ?? 'pulse',
      ),
      defaultGradualVolume: prefs.getBool(_kGradual) ?? true,
      defaultSnoozeEnabled: prefs.getBool(_kSnoozeEnabled) ?? true,
      defaultSnoozeDurationMinutes: prefs.getInt(_kSnooze) ?? 5,
      defaultChallengeType: ChallengeType.fromId(
        prefs.getString(_kDefaultChallenge) ?? 'math',
      ),
      defaultDifficulty:
          ChallengeDifficulty.fromId(prefs.getString(_kDifficulty) ?? 'medium'),
      defaultChallengeCount: prefs.getInt(_kChallengeCount) ?? 3,
      defaultTypingAccuracy: prefs.getInt(_kTypingAcc) ?? 90,
      defaultMemoryComplexity: prefs.getInt(_kMemoryComp) ?? 4,
      defaultRandomChallenge: prefs.getBool(_kRandomChallenge) ?? false,
      playAlarmDuringChallenges: prefs.getBool(_kPlayDuringChallenges) ?? true,
      useChallengeSoundEffects: prefs.getBool(_kUseChallengeEffects) ?? true,
      challengeTimeLimitSeconds: prefs.getInt(_kChallengeTimeLimit) ?? 60,
      useBuiltInSpeaker: prefs.getBool(_kUseBuiltInSpeaker) ?? true,
      enforceVolumeFloor: prefs.getBool(_kEnforceVolumeFloor) ?? true,
      minVolumeFloorPercent: prefs.getInt(_kMinVolumeFloorPercent) ?? 60,
      postWakeCheckEnabled: prefs.getBool(_kPostWakeEnabled) ?? true,
      postWakeCheckDelayMinutes: prefs.getInt(_kPostWakeDelayMin) ?? 4,
      emergencyStopMode: EmergencyStopMode.fromId(
        prefs.getString(_kEmergencyStopMode) ?? 'hold3s',
      ),
      bedtimeReminderEnabled: prefs.getBool(_kBedtimeEnabled) ?? false,
      targetWakeHour: prefs.getInt(_kWakeHour) ?? 6,
      targetWakeMinute: prefs.getInt(_kWakeMinute) ?? 0,
      targetSleepDurationMinutes: prefs.getInt(_kSleepMinutes) ?? 480,
      morningRoutineReminderEnabled: prefs.getBool(_kMorningRoutine) ?? false,
      onboardingCompleted: prefs.getBool(_kOnboarding) ?? false,
    );

    state = loaded;
    await ref.read(nativeAlarmBridgeProvider).syncNativeSettings(loaded);
  }

  Future<void> updateSettings(UserSettingsModel next) async {
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setString(_kTheme, next.themePreference.id),
      prefs.setString(_kAccent, next.accentColor.id),
      prefs.setBool(_kUiSchema, true),
      prefs.setBool(_kUse24Hour, next.use24HourFormat),
      prefs.setString(_kSoundId, next.defaultSoundId),
      prefs.setDouble(_kVolume, next.defaultVolume),
      prefs.setBool(_kVibrate, next.defaultVibrate),
      prefs.setString(_kVibrationPattern, next.defaultVibrationPattern.id),
      prefs.setBool(_kGradual, next.defaultGradualVolume),
      prefs.setBool(_kSnoozeEnabled, next.defaultSnoozeEnabled),
      prefs.setInt(_kSnooze, next.defaultSnoozeDurationMinutes),
      prefs.setString(_kDefaultChallenge, next.defaultChallengeType.id),
      prefs.setString(_kDifficulty, next.defaultDifficulty.id),
      prefs.setInt(_kChallengeCount, next.defaultChallengeCount),
      prefs.setInt(_kTypingAcc, next.defaultTypingAccuracy),
      prefs.setInt(_kMemoryComp, next.defaultMemoryComplexity),
      prefs.setBool(_kRandomChallenge, next.defaultRandomChallenge),
      prefs.setBool(_kPlayDuringChallenges, next.playAlarmDuringChallenges),
      prefs.setBool(_kUseChallengeEffects, next.useChallengeSoundEffects),
      prefs.setInt(_kChallengeTimeLimit, next.challengeTimeLimitSeconds),
      prefs.setBool(_kUseBuiltInSpeaker, next.useBuiltInSpeaker),
      prefs.setBool(_kEnforceVolumeFloor, next.enforceVolumeFloor),
      prefs.setInt(_kMinVolumeFloorPercent, next.minVolumeFloorPercent),
      prefs.setBool(_kPostWakeEnabled, next.postWakeCheckEnabled),
      prefs.setInt(_kPostWakeDelayMin, next.postWakeCheckDelayMinutes),
      prefs.setString(_kEmergencyStopMode, next.emergencyStopMode.id),
      prefs.setBool(_kBedtimeEnabled, next.bedtimeReminderEnabled),
      prefs.setInt(_kWakeHour, next.targetWakeHour),
      prefs.setInt(_kWakeMinute, next.targetWakeMinute),
      prefs.setInt(_kSleepMinutes, next.targetSleepDurationMinutes),
      prefs.setBool(_kMorningRoutine, next.morningRoutineReminderEnabled),
      prefs.setBool(_kOnboarding, next.onboardingCompleted),
    ]);

    final bridge = ref.read(nativeAlarmBridgeProvider);
    await bridge.syncNativeSettings(next);
    final bedtime = next.suggestedBedtime;
    await bridge.scheduleBedtimeReminder(
      enabled: next.bedtimeReminderEnabled,
      hour: bedtime.hour,
      minute: bedtime.minute,
    );
    await bridge.scheduleMorningRoutineReminder(
      enabled: next.morningRoutineReminderEnabled,
      hour: next.targetWakeHour,
      minute: next.targetWakeMinute,
    );
  }
}

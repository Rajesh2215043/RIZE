import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:rize/core/constants/app_constants.dart';
import 'package:rize/core/errors/app_exception.dart';
import 'package:rize/core/permissions/permission_models.dart';
import 'package:rize/data/models/active_session_model.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/user_settings_model.dart';

class ScheduleResult {
  final bool success;
  final bool scheduledExact;
  final String? error;

  const ScheduleResult({
    required this.success,
    required this.scheduledExact,
    this.error,
  });
}

class NativeAlarmBridge {
  static const MethodChannel _method = MethodChannel(AppConstants.methodChannelName);
  static const EventChannel _events = EventChannel(AppConstants.eventChannelName);

  Stream<Map<String, dynamic>>? _eventStream;

  Stream<Map<String, dynamic>> get alarmEvents {
    _eventStream ??= _events.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return Map<String, dynamic>.from(event);
      }
      return <String, dynamic>{};
    });
    return _eventStream!;
  }

  Future<ScheduleResult> scheduleAlarm(AlarmModel alarm, int triggerTimeMillis) async {
    try {
      final result = await _method.invokeMapMethod<String, dynamic>('scheduleAlarm', {
        'alarmJson': alarm.toJsonString(),
        'triggerTimeMillis': triggerTimeMillis,
      });
      return ScheduleResult(
        success: result?['success'] as bool? ?? false,
        scheduledExact: result?['scheduledExact'] as bool? ?? false,
        error: result?['error'] as String?,
      );
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Failed to schedule native alarm.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> cancelAlarm(String alarmId, int nativeId) async {
    try {
      await _method.invokeMethod('cancelAlarm', {
        'alarmId': alarmId,
        'nativeId': nativeId,
      });
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Failed to cancel alarm.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> syncAllAlarms(List<AlarmModel> alarms) async {
    try {
      await _method.invokeMethod('syncAllAlarms', {
        'alarmsJson': alarms.map((a) => a.toJsonString()).toList(),
      });
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Failed to synchronize alarms with Android.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> syncNativeSettings(UserSettingsModel settings) async {
    try {
      await _method.invokeMethod('syncNativeSettings', {
        'settingsJson': jsonEncode(settings.toNativeSettingsMap()),
      });
    } on PlatformException {
      // Ignore in unit tests or unsupported channels
    } on MissingPluginException {
      // Ignore in unit tests
    }
  }

  Future<List<AlarmModel>> getNativeStoredAlarms() async {
    try {
      final rawList = await _method.invokeListMethod<String>('getStoredAlarms') ?? [];
      return rawList
          .map((s) => AlarmModel.fromJson(jsonDecode(s) as Map<String, dynamic>))
          .toList();
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Failed to read native alarm store.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> triggerTestAlarm(AlarmModel alarm) async {
    try {
      await _method.invokeMethod('triggerTestAlarm', {
        'alarmJson': alarm.toJsonString(),
      });
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Failed to launch test alarm.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<ActiveSessionModel?> getActiveSession() async {
    try {
      final raw = await _method.invokeMethod<String>('getActiveSession');
      if (raw == null || raw.isEmpty) return null;
      return ActiveSessionModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveActiveSession(ActiveSessionModel session) async {
    try {
      await _method.invokeMethod('saveActiveSession', {
        'sessionJson': session.toJsonString(),
      });
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Failed to persist active challenge session.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> completeActiveAlarm(String alarmId) async {
    try {
      await _method.invokeMethod('completeActiveAlarm', {'alarmId': alarmId});
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Failed to complete alarm.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> snoozeActiveAlarm(String alarmId, int durationMinutes) async {
    try {
      await _method.invokeMethod('snoozeActiveAlarm', {
        'alarmId': alarmId,
        'durationMinutes': durationMinutes,
      });
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Failed to snooze alarm.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> emergencyStopActiveAlarm(String alarmId) async {
    try {
      await _method.invokeMethod('emergencyStopActiveAlarm', {'alarmId': alarmId});
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Failed to stop alarm.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> setChallengeAudioPaused(bool paused) async {
    try {
      await _method.invokeMethod('setChallengeAudioPaused', {'paused': paused});
    } on PlatformException {
      // Ignore in tests
    } on MissingPluginException {
      // Ignore in tests
    }
  }

  Future<void> playChallengeSoundEffect({bool correct = true}) async {
    try {
      await _method.invokeMethod('playChallengeSoundEffect', {'correct': correct});
    } on PlatformException {
      // Ignore in tests
    } on MissingPluginException {
      // Ignore in tests
    }
  }

  Future<bool> isAlarmActivityActive() async {
    try {
      return await _method.invokeMethod<bool>('isAlarmActivityActive') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> consumePendingNativeEvents() async {
    try {
      final raw = await _method.invokeListMethod<dynamic>('consumePendingNativeEvents') ?? [];
      return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } on PlatformException {
      return [];
    }
  }

  Future<void> previewSound({
    required String soundId,
    String? customUri,
    required double volume,
  }) async {
    try {
      await _method.invokeMethod('previewSound', {
        'soundId': soundId,
        'customUri': customUri,
        'volume': volume,
      });
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Unable to play selected audio.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> stopSoundPreview() async {
    try {
      await _method.invokeMethod('stopSoundPreview');
    } on PlatformException {
      // Ignore cleanup errors
    }
  }

  Future<void> previewVibration(String patternId) async {
    try {
      await _method.invokeMethod('previewVibration', {'pattern': patternId});
    } on PlatformException {
      // Ignore on devices without vibrator
    }
  }

  Future<void> setRingBackLock(bool locked) async {
    try {
      await _method.invokeMethod('setRingBackLock', {'locked': locked});
    } on PlatformException {
      // Ignore if running in test environment
    }
  }

  Future<bool> exitAlarmScreen() async {
    try {
      return await _method.invokeMethod<bool>('exitAlarmScreen') ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> isDeviceLocked() async {
    try {
      return await _method.invokeMethod<bool>('isDeviceLocked') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> requestUnlockPhone() async {
    try {
      return await _method.invokeMethod<bool>('requestUnlockPhone') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> scheduleBedtimeReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    try {
      await _method.invokeMethod('scheduleBedtimeReminder', {
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
      });
    } on PlatformException {
      // Non-fatal reminder error
    }
  }

  Future<void> scheduleMorningRoutineReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    try {
      await _method.invokeMethod('scheduleMorningRoutineReminder', {
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
      });
    } on PlatformException {
      // Non-fatal reminder error
    }
  }

  Future<RizePermissionSnapshot> checkAllPermissions() async {
    try {
      final map = await _method.invokeMapMethod<String, dynamic>('checkAllPermissions') ?? {};
      return RizePermissionSnapshot(
        overlay: PermissionStatusState.fromId(map['overlay'] as String?),
        fullScreenIntent: PermissionStatusState.fromId(map['fullScreenIntent'] as String?),
        exactAlarm: PermissionStatusState.fromId(map['exactAlarm'] as String?),
        notifications: PermissionStatusState.fromId(map['notifications'] as String?),
        batteryOptimization: PermissionStatusState.fromId(map['batteryOptimization'] as String?),
        vibration: PermissionStatusState.fromId(map['vibration'] as String?),
        camera: PermissionStatusState.fromId(map['camera'] as String?),
        backgroundOperation: PermissionStatusState.fromId(map['backgroundOperation'] as String?),
        manufacturer: map['manufacturer'] as String? ?? 'Android',
        model: map['model'] as String? ?? '',
        sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 34,
        manufacturerGuidance: map['manufacturerGuidance'] as String? ?? '',
      );
    } on PlatformException {
      return const RizePermissionSnapshot();
    }
  }

  Future<bool> requestNotificationPermission() async {
    try {
      return await _method.invokeMethod<bool>('requestNotificationPermission') ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestCameraPermission() async {
    try {
      return await _method.invokeMethod<bool>('requestCameraPermission') ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> openPermissionSettings(RizePermissionType type) async {
    try {
      await _method.invokeMethod('openPermissionSettings', {'type': type.name});
    } on PlatformException catch (e) {
      throw AppException(
        e.message ?? 'Could not open system settings.',
        code: e.code,
        cause: e,
      );
    }
  }
}

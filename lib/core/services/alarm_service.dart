import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/core/errors/app_exception.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/utils/alarm_calculator.dart';
import 'package:rize/data/database/rize_database.dart';
import 'package:rize/data/models/active_session_model.dart';
import 'package:rize/data/models/alarm_history_model.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/models/custom_sound_model.dart';
import 'package:rize/data/models/registered_qr_model.dart';
import 'package:rize/data/repositories/alarm_repository.dart';
import 'package:rize/data/repositories/custom_sound_repository.dart';
import 'package:rize/data/repositories/history_repository.dart';
import 'package:rize/data/repositories/qr_repository.dart';
import 'package:uuid/uuid.dart';

final alarmRepositoryProvider = Provider<AlarmRepository>(
  (ref) => AlarmRepository(RizeDatabase.instance),
);

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => HistoryRepository(RizeDatabase.instance),
);

final qrRepositoryProvider = Provider<QrRepository>(
  (ref) => QrRepository(RizeDatabase.instance),
);

final customSoundRepositoryProvider = Provider<CustomSoundRepository>(
  (ref) => CustomSoundRepository(RizeDatabase.instance),
);

final alarmsProvider = AsyncNotifierProvider<AlarmsNotifier, List<AlarmModel>>(
  AlarmsNotifier.new,
);

final historyProvider = AsyncNotifierProvider<HistoryNotifier, List<AlarmHistoryModel>>(
  HistoryNotifier.new,
);

final qrCodesProvider = AsyncNotifierProvider<QrCodesNotifier, List<RegisteredQrModel>>(
  QrCodesNotifier.new,
);

final customSoundsProvider =
    AsyncNotifierProvider<CustomSoundsNotifier, List<CustomSoundModel>>(
  CustomSoundsNotifier.new,
);

final activeSessionProvider =
    NotifierProvider<ActiveSessionNotifier, ActiveSessionModel?>(ActiveSessionNotifier.new);

class AlarmsNotifier extends AsyncNotifier<List<AlarmModel>> {
  static const _uuid = Uuid();

  @override
  Future<List<AlarmModel>> build() async {
    return _loadAndSync();
  }

  Future<List<AlarmModel>> _loadAndSync() async {
    final repo = ref.read(alarmRepositoryProvider);
    final bridge = ref.read(nativeAlarmBridgeProvider);

    var alarms = await repo.getAll();

    // Sync any one-time alarm auto-disable states or skip expirations from native store
    try {
      final nativeAlarms = await bridge.getNativeStoredAlarms();
      final nativeMap = {for (final a in nativeAlarms) a.id: a};
      var changed = false;
      for (var i = 0; i < alarms.length; i++) {
        final local = alarms[i];
        final nat = nativeMap[local.id];
        if (nat != null && nat.updatedAtMillis > local.updatedAtMillis) {
          await repo.upsert(nat);
          alarms[i] = nat;
          changed = true;
        }
      }
      if (changed) {
        alarms = await repo.getAll();
      }
      await bridge.syncAllAlarms(alarms);
    } catch (_) {
      // Native channel might not be ready in unit tests
    }

    // Consume pending missed alarm events logged by native BroadcastReceiver/BootReceiver
    try {
      final pending = await bridge.consumePendingNativeEvents();
      if (pending.isNotEmpty) {
        final historyRepo = ref.read(historyRepositoryProvider);
        for (final evt in pending) {
          final eventType = evt['eventType'] as String? ?? '';
          if (eventType == 'missed') {
            final challengesRaw = (evt['challengeTypes'] as List<dynamic>? ?? ['math'])
                .map((e) => ChallengeType.fromId(e as String))
                .toList();
            await historyRepo.insert(
              AlarmHistoryModel(
                id: _uuid.v4(),
                alarmId: evt['alarmId'] as String? ?? '',
                alarmLabel: evt['alarmLabel'] as String? ?? 'Alarm',
                scheduledTimeMillis: (evt['scheduledTimeMillis'] as num?)?.toInt() ??
                    DateTime.now().millisecondsSinceEpoch,
                dismissedTimeMillis: null,
                challengeTypes: challengesRaw,
                difficulty: ChallengeDifficulty.fromId(evt['difficulty'] as String? ?? 'medium'),
                snoozeCount: (evt['snoozeCount'] as num?)?.toInt() ?? 0,
                completionDurationSeconds: 0,
                status: AlarmOutcomeStatus.missed,
              ),
            );
          }
        }
        ref.invalidate(historyProvider);
      }
    } catch (_) {}

    return alarms;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_loadAndSync);
  }

  Future<void> saveAlarm(AlarmModel alarm) async {
    final repo = ref.read(alarmRepositoryProvider);
    final bridge = ref.read(nativeAlarmBridgeProvider);

    final updated = alarm.copyWith(
      updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
    );

    if (updated.isEnabled) {
      final trigger = AlarmCalculator.nextTriggerTime(updated);
      if (trigger == null) {
        throw const AppException('Could not calculate next alarm trigger time.');
      }
      final result = await bridge.scheduleAlarm(updated, trigger.millisecondsSinceEpoch);
      if (!result.success) {
        throw AppException(
          result.error ??
              'Android rejected scheduling this alarm. Please verify Exact Alarm and Notification permissions.',
        );
      }
    } else {
      await bridge.cancelAlarm(updated.id, updated.nativeId);
    }

    await repo.upsert(updated);
    final all = await repo.getAll();
    state = AsyncValue.data(all);
  }

  Future<void> toggleAlarm(AlarmModel alarm, bool enabled) async {
    await saveAlarm(
      alarm.copyWith(
        isEnabled: enabled,
        clearSkipUntil: !enabled,
      ),
    );
  }

  Future<void> deleteAlarm(AlarmModel alarm) async {
    final repo = ref.read(alarmRepositoryProvider);
    final bridge = ref.read(nativeAlarmBridgeProvider);

    await bridge.cancelAlarm(alarm.id, alarm.nativeId);
    await repo.delete(alarm.id);
    final all = await repo.getAll();
    state = AsyncValue.data(all);
  }

  Future<void> triggerTestAlarm(AlarmModel alarm) async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    await bridge.triggerTestAlarm(alarm);
    await ref.read(activeSessionProvider.notifier).refresh();
  }

  static int generateNativeId() => Random().nextInt(1 << 29) + 1000;
}

class HistoryNotifier extends AsyncNotifier<List<AlarmHistoryModel>> {
  @override
  Future<List<AlarmHistoryModel>> build() async {
    return ref.read(historyRepositoryProvider).getAll();
  }

  Future<void> recordEntry(AlarmHistoryModel entry) async {
    await ref.read(historyRepositoryProvider).insert(entry);
    state = AsyncValue.data(await ref.read(historyRepositoryProvider).getAll());
  }

  Future<void> updateRoutineCompletion(
    String id, {
    required int completedCount,
    required int totalCount,
  }) async {
    await ref.read(historyRepositoryProvider).updateRoutineCompletion(
          id,
          completedCount: completedCount,
          totalCount: totalCount,
        );
    state = AsyncValue.data(await ref.read(historyRepositoryProvider).getAll());
  }

  Future<void> clearAll() async {
    await ref.read(historyRepositoryProvider).clearAll();
    state = const AsyncValue.data([]);
  }
}

class QrCodesNotifier extends AsyncNotifier<List<RegisteredQrModel>> {
  @override
  Future<List<RegisteredQrModel>> build() async {
    return ref.read(qrRepositoryProvider).getAll();
  }

  Future<void> addOrUpdate(RegisteredQrModel qr) async {
    await ref.read(qrRepositoryProvider).upsert(qr);
    state = AsyncValue.data(await ref.read(qrRepositoryProvider).getAll());
  }

  Future<void> remove(String id) async {
    await ref.read(qrRepositoryProvider).delete(id);
    state = AsyncValue.data(await ref.read(qrRepositoryProvider).getAll());
  }
}

class CustomSoundsNotifier extends AsyncNotifier<List<CustomSoundModel>> {
  @override
  Future<List<CustomSoundModel>> build() async {
    return ref.read(customSoundRepositoryProvider).getAll();
  }

  Future<CustomSoundModel> importAudio({
    required String sourcePath,
    required String originalName,
  }) async {
    final model = await ref.read(customSoundRepositoryProvider).importAudioFile(
          sourcePath: sourcePath,
          originalName: originalName,
        );
    state = AsyncValue.data(await ref.read(customSoundRepositoryProvider).getAll());
    return model;
  }

  Future<void> deleteSound(CustomSoundModel sound) async {
    await ref.read(customSoundRepositoryProvider).delete(sound);
    state = AsyncValue.data(await ref.read(customSoundRepositoryProvider).getAll());
  }
}

class ActiveSessionNotifier extends Notifier<ActiveSessionModel?> {
  static const _uuid = Uuid();

  @override
  ActiveSessionModel? build() {
    Future.microtask(refresh);
    return null;
  }

  Future<ActiveSessionModel?> refresh() async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    final session = await bridge.getActiveSession();
    state = session;
    return session;
  }

  Future<void> updateProgress(ActiveSessionModel updated) async {
    state = updated;
    await ref.read(nativeAlarmBridgeProvider).saveActiveSession(updated);
  }

  Future<void> advanceChallenge(Map<String, dynamic>? completionMeta) async {
    final current = state;
    if (current == null) return;
    final nextIndex = current.currentChallengeIndex + 1;
    final updated = current.copyWith(
      currentChallengeIndex: nextIndex,
      currentChallengeProgress: const {},
    );
    await updateProgress(updated);
  }

  Future<String?> completeAlarm() async {
    final current = state;
    if (current == null) return null;

    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    final durationSecs = ((nowMillis - current.triggeredAtMillis) / 1000).round().clamp(1, 86400);

    final alarmRepo = ref.read(alarmRepositoryProvider);
    final alarm = await alarmRepo.getById(current.alarmId);
    final routineTotal = (alarm != null && alarm.showMemoAfterAlarm)
        ? alarm.routineChecklist.length
        : 0;

    final entryId = _uuid.v4();
    final historyEntry = AlarmHistoryModel(
      id: entryId,
      alarmId: current.alarmId,
      alarmLabel: current.alarmLabel,
      scheduledTimeMillis: current.scheduledTimeMillis,
      dismissedTimeMillis: nowMillis,
      challengeTypes: current.challenges.map((c) => c.type).toList(),
      difficulty: current.challenges.isNotEmpty
          ? current.challenges.first.difficulty
          : ChallengeDifficulty.medium,
      snoozeCount: current.snoozeCount,
      completionDurationSeconds: durationSecs,
      status: AlarmOutcomeStatus.completed,
      routineCompletedCount: 0,
      routineTotalCount: routineTotal,
    );

    await ref.read(historyProvider.notifier).recordEntry(historyEntry);
    await ref.read(nativeAlarmBridgeProvider).completeActiveAlarm(current.alarmId);

    if (alarm != null && alarm.isQuickNap && !current.isTestSession) {
      await ref.read(alarmsProvider.notifier).deleteAlarm(alarm);
    } else {
      ref.invalidate(alarmsProvider);
    }

    state = null;
    return entryId;
  }

  Future<void> snoozeAlarm(int minutes) async {
    final current = state;
    if (current == null) return;
    await ref.read(nativeAlarmBridgeProvider).snoozeActiveAlarm(current.alarmId, minutes);
    state = null;
  }

  Future<void> emergencyStop() async {
    final current = state;
    if (current == null) return;

    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    final durationSecs = ((nowMillis - current.triggeredAtMillis) / 1000).round().clamp(1, 86400);

    final alarmRepo = ref.read(alarmRepositoryProvider);
    final alarm = await alarmRepo.getById(current.alarmId);

    final historyEntry = AlarmHistoryModel(
      id: _uuid.v4(),
      alarmId: current.alarmId,
      alarmLabel: current.alarmLabel,
      scheduledTimeMillis: current.scheduledTimeMillis,
      dismissedTimeMillis: nowMillis,
      challengeTypes: current.challenges.map((c) => c.type).toList(),
      difficulty: current.challenges.isNotEmpty
          ? current.challenges.first.difficulty
          : ChallengeDifficulty.medium,
      snoozeCount: current.snoozeCount,
      completionDurationSeconds: durationSecs,
      status: AlarmOutcomeStatus.emergencyStopped,
    );

    await ref.read(historyProvider.notifier).recordEntry(historyEntry);
    await ref.read(nativeAlarmBridgeProvider).emergencyStopActiveAlarm(current.alarmId);

    if (alarm != null && alarm.isQuickNap && !current.isTestSession) {
      await ref.read(alarmsProvider.notifier).deleteAlarm(alarm);
    } else {
      ref.invalidate(alarmsProvider);
    }

    state = null;
  }
}

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/core/errors/app_exception.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/data/models/alarm_history_model.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/registered_qr_model.dart';
import 'package:rize/data/models/user_settings_model.dart';
import 'package:rize/data/repositories/settings_repository.dart';

class BackupRestoreSummary {
  final int alarmsRestored;
  final int qrCodesRestored;
  final int historyRestored;

  const BackupRestoreSummary({
    required this.alarmsRestored,
    required this.qrCodesRestored,
    required this.historyRestored,
  });
}

class BackupService {
  BackupService._();

  static const int currentSchemaVersion = 1;

  static Future<String> buildBackupJson(WidgetRef ref) async {
    final alarms = await ref.read(alarmRepositoryProvider).getAll();
    final qrCodes = await ref.read(qrRepositoryProvider).getAll();
    final history = await ref.read(historyRepositoryProvider).getAll();
    final settings = ref.read(settingsProvider);

    final payload = {
      'app': 'RIZE',
      'schemaVersion': currentSchemaVersion,
      'exportedAtMillis': DateTime.now().millisecondsSinceEpoch,
      'settings': settings.toJson(),
      'alarms': alarms.map((a) => a.toJson()).toList(),
      'qrCodes': qrCodes.map((q) => q.toMap()).toList(),
      'history': history.map((h) => h.toMap()).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static Future<BackupRestoreSummary> restoreFromJsonString(
    String rawJson,
    WidgetRef ref,
  ) async {
    final Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Root JSON must be an object');
      }
      data = decoded;
    } catch (e) {
      throw AppException('Invalid backup file format: $e');
    }

    if (data['app'] != 'RIZE') {
      throw const AppException('This file is not a valid RIZE backup.');
    }

    final alarmRepo = ref.read(alarmRepositoryProvider);
    final qrRepo = ref.read(qrRepositoryProvider);
    final historyRepo = ref.read(historyRepositoryProvider);

    // 1. Settings
    final rawSettings = data['settings'];
    if (rawSettings is Map) {
      final parsedSettings = UserSettingsModel.fromJson(
        Map<String, dynamic>.from(rawSettings),
      );
      await ref.read(settingsProvider.notifier).updateSettings(parsedSettings);
    }

    // 2. Alarms
    var alarmsCount = 0;
    final rawAlarms = data['alarms'];
    if (rawAlarms is List) {
      for (final item in rawAlarms) {
        if (item is Map) {
          final alarm = AlarmModel.fromJson(Map<String, dynamic>.from(item));
          await alarmRepo.upsert(alarm);
          alarmsCount++;
        }
      }
    }

    // 3. QR Codes
    var qrCount = 0;
    final rawQrs = data['qrCodes'];
    if (rawQrs is List) {
      for (final item in rawQrs) {
        if (item is Map) {
          final qr = RegisteredQrModel.fromMap(Map<String, dynamic>.from(item));
          await qrRepo.upsert(qr);
          qrCount++;
        }
      }
    }

    // 4. History
    var historyCount = 0;
    final rawHistory = data['history'];
    if (rawHistory is List) {
      for (final item in rawHistory) {
        if (item is Map) {
          final entry =
              AlarmHistoryModel.fromMap(Map<String, dynamic>.from(item));
          await historyRepo.insert(entry);
          historyCount++;
        }
      }
    }

    await ref.read(alarmsProvider.notifier).refresh();
    ref.invalidate(qrCodesProvider);
    ref.invalidate(historyProvider);

    return BackupRestoreSummary(
      alarmsRestored: alarmsCount,
      qrCodesRestored: qrCount,
      historyRestored: historyCount,
    );
  }
}

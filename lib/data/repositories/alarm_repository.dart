import 'dart:convert';

import 'package:rize/data/database/rize_database.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:sqflite/sqflite.dart';

class AlarmRepository {
  final RizeDatabase _dbHelper;

  AlarmRepository(this._dbHelper);

  Future<List<AlarmModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query('alarms', orderBy: 'updated_at_millis DESC');
    final list = rows
        .map((r) => AlarmModel.fromJson(
              jsonDecode(r['payload_json'] as String) as Map<String, dynamic>,
            ))
        .toList();

    list.sort((a, b) {
      final aMin = a.hour * 60 + a.minute;
      final bMin = b.hour * 60 + b.minute;
      return aMin.compareTo(bMin);
    });
    return list;
  }

  Future<AlarmModel?> getById(String id) async {
    final db = await _dbHelper.database;
    final rows = await db.query('alarms', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return AlarmModel.fromJson(
      jsonDecode(rows.first['payload_json'] as String) as Map<String, dynamic>,
    );
  }

  Future<void> upsert(AlarmModel alarm) async {
    final db = await _dbHelper.database;
    await db.insert(
      'alarms',
      {
        'id': alarm.id,
        'native_id': alarm.nativeId,
        'payload_json': alarm.toJsonString(),
        'updated_at_millis': alarm.updatedAtMillis,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('alarms', where: 'id = ?', whereArgs: [id]);
  }
}

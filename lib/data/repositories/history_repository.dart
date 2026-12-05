import 'package:rize/data/database/rize_database.dart';
import 'package:rize/data/models/alarm_history_model.dart';
import 'package:sqflite/sqflite.dart';

class HistoryRepository {
  final RizeDatabase _dbHelper;

  HistoryRepository(this._dbHelper);

  Future<List<AlarmHistoryModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'alarm_history',
      orderBy: 'scheduled_time_millis DESC',
    );
    return rows.map(AlarmHistoryModel.fromMap).toList();
  }

  Future<void> insert(AlarmHistoryModel entry) async {
    final db = await _dbHelper.database;
    await db.insert(
      'alarm_history',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateRoutineCompletion(
    String id, {
    required int completedCount,
    required int totalCount,
  }) async {
    final db = await _dbHelper.database;
    await db.update(
      'alarm_history',
      {
        'routine_completed_count': completedCount,
        'routine_total_count': totalCount,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAll() async {
    final db = await _dbHelper.database;
    await db.delete('alarm_history');
  }
}

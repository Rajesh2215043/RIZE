import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class RizeDatabase {
  RizeDatabase._();
  static final RizeDatabase instance = RizeDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'rize_alarm.db');
    _db = await openDatabase(
      fullPath,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE alarms (
            id TEXT PRIMARY KEY,
            native_id INTEGER NOT NULL,
            payload_json TEXT NOT NULL,
            updated_at_millis INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE alarm_history (
            id TEXT PRIMARY KEY,
            alarm_id TEXT NOT NULL,
            alarm_label TEXT NOT NULL,
            scheduled_time_millis INTEGER NOT NULL,
            dismissed_time_millis INTEGER,
            challenge_types TEXT NOT NULL,
            difficulty TEXT NOT NULL,
            snooze_count INTEGER NOT NULL DEFAULT 0,
            completion_duration_seconds INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL,
            routine_completed_count INTEGER NOT NULL DEFAULT 0,
            routine_total_count INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_history_scheduled ON alarm_history (scheduled_time_millis DESC)
        ''');

        await db.execute('''
          CREATE TABLE registered_qr_codes (
            id TEXT PRIMARY KEY,
            label TEXT NOT NULL,
            location_name TEXT NOT NULL,
            code_value TEXT NOT NULL,
            created_at_millis INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE custom_sounds (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            file_path TEXT NOT NULL,
            created_at_millis INTEGER NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS custom_sounds (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              file_path TEXT NOT NULL,
              created_at_millis INTEGER NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute('''
            ALTER TABLE alarm_history ADD COLUMN routine_completed_count INTEGER NOT NULL DEFAULT 0
          ''');
          await db.execute('''
            ALTER TABLE alarm_history ADD COLUMN routine_total_count INTEGER NOT NULL DEFAULT 0
          ''');
        }
      },
    );
    return _db!;
  }
}

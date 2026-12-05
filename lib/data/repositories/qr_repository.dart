import 'package:rize/data/database/rize_database.dart';
import 'package:rize/data/models/registered_qr_model.dart';
import 'package:sqflite/sqflite.dart';

class QrRepository {
  final RizeDatabase _dbHelper;

  QrRepository(this._dbHelper);

  Future<List<RegisteredQrModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'registered_qr_codes',
      orderBy: 'created_at_millis DESC',
    );
    return rows.map(RegisteredQrModel.fromMap).toList();
  }

  Future<RegisteredQrModel?> getById(String id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'registered_qr_codes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return RegisteredQrModel.fromMap(rows.first);
  }

  Future<void> upsert(RegisteredQrModel qr) async {
    final db = await _dbHelper.database;
    await db.insert(
      'registered_qr_codes',
      qr.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('registered_qr_codes', where: 'id = ?', whereArgs: [id]);
  }
}

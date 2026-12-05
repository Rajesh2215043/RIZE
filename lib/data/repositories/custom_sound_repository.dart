import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rize/data/database/rize_database.dart';
import 'package:rize/data/models/custom_sound_model.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class CustomSoundRepository {
  final RizeDatabase _dbProvider;
  static const _uuid = Uuid();

  CustomSoundRepository(this._dbProvider);

  Future<List<CustomSoundModel>> getAll() async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'custom_sounds',
      orderBy: 'created_at_millis DESC',
    );
    final result = <CustomSoundModel>[];
    for (final row in rows) {
      final model = CustomSoundModel.fromRow(row);
      if (await File(model.filePath).exists()) {
        result.add(model);
      } else {
        await db.delete('custom_sounds', where: 'id = ?', whereArgs: [model.id]);
      }
    }
    return result;
  }

  Future<CustomSoundModel> importAudioFile({
    required String sourcePath,
    required String originalName,
  }) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Selected audio file could not be read.');
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final soundsDir = Directory(p.join(docsDir.path, 'custom_sounds'));
    if (!await soundsDir.exists()) {
      await soundsDir.create(recursive: true);
    }

    final id = _uuid.v4();
    final ext = p.extension(originalName).isNotEmpty
        ? p.extension(originalName)
        : (p.extension(sourcePath).isNotEmpty ? p.extension(sourcePath) : '.audio');
    final destPath = p.join(soundsDir.path, '$id$ext');
    await sourceFile.copy(destPath);

    final displayName = originalName.trim().isNotEmpty
        ? originalName.trim()
        : p.basename(sourcePath);

    final model = CustomSoundModel(
      id: id,
      name: displayName,
      filePath: destPath,
      createdAtMillis: DateTime.now().millisecondsSinceEpoch,
    );

    final db = await _dbProvider.database;
    await db.insert(
      'custom_sounds',
      model.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return model;
  }

  Future<void> delete(CustomSoundModel sound) async {
    final db = await _dbProvider.database;
    await db.delete('custom_sounds', where: 'id = ?', whereArgs: [sound.id]);
    try {
      final f = File(sound.filePath);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }
}

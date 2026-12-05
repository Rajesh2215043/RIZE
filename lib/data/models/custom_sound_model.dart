class CustomSoundModel {
  final String id;
  final String name;
  final String filePath;
  final int createdAtMillis;

  const CustomSoundModel({
    required this.id,
    required this.name,
    required this.filePath,
    required this.createdAtMillis,
  });

  Map<String, Object?> toRow() {
    return {
      'id': id,
      'name': name,
      'file_path': filePath,
      'created_at_millis': createdAtMillis,
    };
  }

  factory CustomSoundModel.fromRow(Map<String, Object?> row) {
    return CustomSoundModel(
      id: row['id'] as String,
      name: row['name'] as String,
      filePath: row['file_path'] as String,
      createdAtMillis: (row['created_at_millis'] as num).toInt(),
    );
  }
}

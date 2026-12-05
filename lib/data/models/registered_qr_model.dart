class RegisteredQrModel {
  final String id;
  final String label;
  final String locationName;
  final String codeValue;
  final int createdAtMillis;

  const RegisteredQrModel({
    required this.id,
    required this.label,
    required this.locationName,
    required this.codeValue,
    required this.createdAtMillis,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'location_name': locationName,
      'code_value': codeValue,
      'created_at_millis': createdAtMillis,
    };
  }

  factory RegisteredQrModel.fromMap(Map<String, dynamic> map) {
    return RegisteredQrModel(
      id: map['id'] as String,
      label: map['label'] as String,
      locationName: map['location_name'] as String? ?? '',
      codeValue: map['code_value'] as String,
      createdAtMillis: (map['created_at_millis'] as num).toInt(),
    );
  }
}

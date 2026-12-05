enum ChallengeType {
  math(
    id: 'math',
    title: 'Math',
    subtitle: 'Solve arithmetic equations',
    defaultCount: 3,
    minCount: 1,
    maxCount: 10,
  ),
  typing(
    id: 'typing',
    title: 'Typing',
    subtitle: 'Type a passage accurately',
    defaultCount: 1,
    minCount: 1,
    maxCount: 3,
  ),
  memory(
    id: 'memory',
    title: 'Memory',
    subtitle: 'Repeat the tile sequence',
    defaultCount: 3,
    minCount: 2,
    maxCount: 8,
  ),
  pattern(
    id: 'pattern',
    title: 'Pattern',
    subtitle: 'Find the missing sequence element',
    defaultCount: 3,
    minCount: 1,
    maxCount: 8,
  ),
  slidingPuzzle(
    id: 'slidingPuzzle',
    title: 'Sliding Puzzle',
    subtitle: 'Arrange numbered tiles in order',
    defaultCount: 1,
    minCount: 1,
    maxCount: 3,
  ),
  shake(
    id: 'shake',
    title: 'Shake',
    subtitle: 'Physically shake your phone',
    defaultCount: 25,
    minCount: 10,
    maxCount: 80,
  ),
  qr(
    id: 'qr',
    title: 'QR Code',
    subtitle: 'Scan a registered QR code away from bed',
    defaultCount: 1,
    minCount: 1,
    maxCount: 3,
  );

  final String id;
  final String title;
  final String subtitle;
  final int defaultCount;
  final int minCount;
  final int maxCount;

  const ChallengeType({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.defaultCount,
    required this.minCount,
    required this.maxCount,
  });

  static ChallengeType fromId(String id) {
    return ChallengeType.values.firstWhere(
      (e) => e.id == id,
      orElse: () => ChallengeType.math,
    );
  }
}

enum ChallengeDifficulty {
  easy('easy', 'Easy'),
  medium('medium', 'Medium'),
  hard('hard', 'Hard'),
  extreme('extreme', 'Extreme');

  final String id;
  final String label;
  const ChallengeDifficulty(this.id, this.label);

  static ChallengeDifficulty fromId(String id) {
    return ChallengeDifficulty.values.firstWhere(
      (e) => e.id == id,
      orElse: () => ChallengeDifficulty.medium,
    );
  }
}

class ChallengeConfig {
  final ChallengeType type;
  final ChallengeDifficulty difficulty;
  final int count;
  final int accuracyThreshold;
  final String? registeredQrId;

  const ChallengeConfig({
    required this.type,
    this.difficulty = ChallengeDifficulty.medium,
    int? count,
    this.accuracyThreshold = 90,
    this.registeredQrId,
  }) : count = count ?? 3;

  factory ChallengeConfig.defaultsFor(
    ChallengeType type, {
    ChallengeDifficulty difficulty = ChallengeDifficulty.medium,
    int accuracyThreshold = 90,
  }) {
    return ChallengeConfig(
      type: type,
      difficulty: difficulty,
      count: type.defaultCount,
      accuracyThreshold: accuracyThreshold,
    );
  }

  ChallengeConfig copyWith({
    ChallengeType? type,
    ChallengeDifficulty? difficulty,
    int? count,
    int? accuracyThreshold,
    String? registeredQrId,
    bool clearQrId = false,
  }) {
    return ChallengeConfig(
      type: type ?? this.type,
      difficulty: difficulty ?? this.difficulty,
      count: count ?? this.count,
      accuracyThreshold: accuracyThreshold ?? this.accuracyThreshold,
      registeredQrId: clearQrId ? null : (registeredQrId ?? this.registeredQrId),
    );
  }

  String get summaryLabel {
    return switch (type) {
      ChallengeType.math => 'Math — $count ${count == 1 ? 'question' : 'questions'}',
      ChallengeType.typing => 'Typing — $accuracyThreshold% accuracy',
      ChallengeType.memory => 'Memory — $count rounds',
      ChallengeType.pattern => 'Pattern — $count ${count == 1 ? 'puzzle' : 'puzzles'}',
      ChallengeType.slidingPuzzle =>
        'Sliding Puzzle — ${difficulty == ChallengeDifficulty.hard || difficulty == ChallengeDifficulty.extreme ? '4×4' : '3×3'}',
      ChallengeType.shake => 'Shake — $count shakes',
      ChallengeType.qr => 'QR Scan — ${registeredQrId == null ? 'Any registered' : 'Specific code'}',
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.id,
      'difficulty': difficulty.id,
      'count': count,
      'accuracyThreshold': accuracyThreshold,
      'registeredQrId': registeredQrId,
    };
  }

  factory ChallengeConfig.fromJson(Map<String, dynamic> json) {
    final type = ChallengeType.fromId(json['type'] as String? ?? 'math');
    return ChallengeConfig(
      type: type,
      difficulty: ChallengeDifficulty.fromId(json['difficulty'] as String? ?? 'medium'),
      count: (json['count'] as num?)?.toInt() ?? type.defaultCount,
      accuracyThreshold: (json['accuracyThreshold'] as num?)?.toInt() ?? 90,
      registeredQrId: json['registeredQrId'] as String?,
    );
  }
}

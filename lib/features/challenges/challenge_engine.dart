import 'package:flutter/material.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/math/math_challenge_widget.dart';
import 'package:rize/features/challenges/memory/memory_challenge_widget.dart';
import 'package:rize/features/challenges/pattern/pattern_challenge_widget.dart';
import 'package:rize/features/challenges/qr/qr_challenge_widget.dart';
import 'package:rize/features/challenges/shake/shake_challenge_widget.dart';
import 'package:rize/features/challenges/sliding_puzzle/sliding_puzzle_challenge_widget.dart';
import 'package:rize/features/challenges/typing/typing_challenge_widget.dart';

typedef ChallengeProgressCallback = void Function(Map<String, dynamic> progress);
typedef ChallengeCompletionCallback = void Function(Map<String, dynamic> metadata);

class ChallengeEngine {
  ChallengeEngine._();

  static Widget buildChallenge({
    Key? key,
    required ChallengeConfig config,
    Map<String, dynamic> initialProgress = const {},
    required ChallengeProgressCallback onProgressChanged,
    required ChallengeCompletionCallback onCompleted,
  }) {
    return switch (config.type) {
      ChallengeType.math => MathChallengeWidget(
          key: key,
          config: config,
          initialProgress: initialProgress,
          onProgressChanged: onProgressChanged,
          onCompleted: onCompleted,
        ),
      ChallengeType.typing => TypingChallengeWidget(
          key: key,
          config: config,
          initialProgress: initialProgress,
          onProgressChanged: onProgressChanged,
          onCompleted: onCompleted,
        ),
      ChallengeType.memory => MemoryChallengeWidget(
          key: key,
          config: config,
          initialProgress: initialProgress,
          onProgressChanged: onProgressChanged,
          onCompleted: onCompleted,
        ),
      ChallengeType.pattern => PatternChallengeWidget(
          key: key,
          config: config,
          initialProgress: initialProgress,
          onProgressChanged: onProgressChanged,
          onCompleted: onCompleted,
        ),
      ChallengeType.slidingPuzzle => SlidingPuzzleChallengeWidget(
          key: key,
          config: config,
          initialProgress: initialProgress,
          onProgressChanged: onProgressChanged,
          onCompleted: onCompleted,
        ),
      ChallengeType.shake => ShakeChallengeWidget(
          key: key,
          config: config,
          initialProgress: initialProgress,
          onProgressChanged: onProgressChanged,
          onCompleted: onCompleted,
        ),
      ChallengeType.qr => QrChallengeWidget(
          key: key,
          config: config,
          initialProgress: initialProgress,
          onProgressChanged: onProgressChanged,
          onCompleted: onCompleted,
        ),
    };
  }
}

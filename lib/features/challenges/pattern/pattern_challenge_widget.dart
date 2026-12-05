import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/challenge_engine.dart';
import 'package:rize/shared/widgets/rize_card.dart';

enum _PatternMode { missingNumber, nextShape, oddOneOut }

class _PatternItem {
  final String? text;
  final IconData? icon;
  final Color? color;
  final double turns;
  final bool isMissingSlot;

  const _PatternItem({
    this.text,
    this.icon,
    this.color,
    this.turns = 0,
    this.isMissingSlot = false,
  });
}

class _PatternPuzzle {
  final _PatternMode mode;
  final String prompt;
  final List<_PatternItem> sequence;
  final List<_PatternItem> options;
  final int correctOptionIndex;

  const _PatternPuzzle({
    required this.mode,
    required this.prompt,
    required this.sequence,
    required this.options,
    required this.correctOptionIndex,
  });
}

class PatternChallengeWidget extends StatefulWidget {
  final ChallengeConfig config;
  final Map<String, dynamic> initialProgress;
  final ChallengeProgressCallback onProgressChanged;
  final ChallengeCompletionCallback onCompleted;

  const PatternChallengeWidget({
    super.key,
    required this.config,
    required this.initialProgress,
    required this.onProgressChanged,
    required this.onCompleted,
  });

  @override
  State<PatternChallengeWidget> createState() => _PatternChallengeWidgetState();
}

class _PatternChallengeWidgetState extends State<PatternChallengeWidget> {
  final Random _rng = Random();

  late int _solvedCount;
  late _PatternPuzzle _puzzle;
  int? _wrongOption;
  int _mistakes = 0;

  @override
  void initState() {
    super.initState();
    _solvedCount = (widget.initialProgress['solvedCount'] as num?)?.toInt() ?? 0;
    _puzzle = _generatePuzzle();
  }

  _PatternPuzzle _generatePuzzle() {
    final mode = _PatternMode.values[(_solvedCount + _rng.nextInt(3)) % 3];
    return switch (mode) {
      _PatternMode.missingNumber => _buildNumberPuzzle(),
      _PatternMode.nextShape => _buildShapePuzzle(),
      _PatternMode.oddOneOut => _buildOddOneOutPuzzle(),
    };
  }

  _PatternPuzzle _buildNumberPuzzle() {
    final diff = widget.config.difficulty;
    final List<int> seq;
    final int missingIdx = 2 + _rng.nextInt(3);

    if (diff == ChallengeDifficulty.easy) {
      final start = 2 + _rng.nextInt(15);
      final step = 3 + _rng.nextInt(7);
      seq = List.generate(5, (i) => start + i * step);
    } else if (diff == ChallengeDifficulty.medium) {
      final start = 2 + _rng.nextInt(8);
      final baseStep = 2 + _rng.nextInt(5);
      var current = start;
      seq = [current];
      for (var i = 1; i < 5; i++) {
        current += baseStep * i;
        seq.add(current);
      }
    } else {
      // Fibonacci-style or alternating multiplier
      if (_rng.nextBool()) {
        final a = 2 + _rng.nextInt(5);
        final b = a + 2 + _rng.nextInt(6);
        seq = [a, b, a + b, b + (a + b), (a + b) + (b + a + b)];
      } else {
        final start = 2 + _rng.nextInt(4);
        final mult = 2 + _rng.nextInt(2);
        final add = 1 + _rng.nextInt(4);
        seq = [start];
        for (var i = 1; i < 5; i++) {
          seq.add(seq.last * mult + add);
        }
      }
    }

    final correctVal = seq[missingIdx];
    final wrongSet = <int>{};
    while (wrongSet.length < 3) {
      final delta = (_rng.nextBool() ? 1 : -1) * (1 + _rng.nextInt(9));
      final candidate = correctVal + delta;
      if (candidate != correctVal && candidate > 0) {
        wrongSet.add(candidate);
      }
    }
    final allVals = [correctVal, ...wrongSet]..shuffle(_rng);
    final correctOpt = allVals.indexOf(correctVal);

    return _PatternPuzzle(
      mode: _PatternMode.missingNumber,
      prompt: 'Find the missing number in the sequence',
      sequence: List.generate(seq.length, (i) {
        if (i == missingIdx) {
          return const _PatternItem(text: '?', isMissingSlot: true);
        }
        return _PatternItem(text: '${seq[i]}');
      }),
      options: allVals.map((v) => _PatternItem(text: '$v')).toList(),
      correctOptionIndex: correctOpt,
    );
  }

  _PatternPuzzle _buildShapePuzzle() {
    const shapes = [
      Icons.change_history_rounded,
      Icons.crop_square_rounded,
      Icons.hexagon_outlined,
      Icons.circle_outlined,
    ];
    const palette = [
      RizeColors.accentPrimary,
      RizeColors.success,
      RizeColors.warning,
      Color(0xFF38BDF8),
    ];

    final startShape = _rng.nextInt(shapes.length);
    final startColor = _rng.nextInt(palette.length);
    final rotateStep = _rng.nextBool() ? 0.25 : 0.125;

    final sequence = List.generate(4, (i) {
      return _PatternItem(
        icon: shapes[(startShape + i) % shapes.length],
        color: palette[(startColor + i) % palette.length],
        turns: i * rotateStep,
      );
    })
      ..add(const _PatternItem(text: '?', isMissingSlot: true));

    final correct = _PatternItem(
      icon: shapes[(startShape + 4) % shapes.length],
      color: palette[(startColor + 4) % palette.length],
      turns: 4 * rotateStep,
    );

    final distractors = [
      _PatternItem(
        icon: shapes[(startShape + 5) % shapes.length],
        color: palette[(startColor + 4) % palette.length],
        turns: 4 * rotateStep,
      ),
      _PatternItem(
        icon: shapes[(startShape + 4) % shapes.length],
        color: palette[(startColor + 5) % palette.length],
        turns: 4 * rotateStep,
      ),
      _PatternItem(
        icon: shapes[(startShape + 6) % shapes.length],
        color: palette[(startColor + 6) % palette.length],
        turns: 2 * rotateStep,
      ),
    ];

    final all = [correct, ...distractors]..shuffle(_rng);
    return _PatternPuzzle(
      mode: _PatternMode.nextShape,
      prompt: 'Identify the next shape in the pattern',
      sequence: sequence,
      options: all,
      correctOptionIndex: all.indexOf(correct),
    );
  }

  _PatternPuzzle _buildOddOneOutPuzzle() {
    final step = 3 + _rng.nextInt(6);
    final base = 4 + _rng.nextInt(12);
    final seq = List.generate(4, (i) => base + i * step);
    final oddIdx = 1 + _rng.nextInt(3);
    seq[oddIdx] = seq[oddIdx] + (_rng.nextBool() ? 2 : 3);

    return _PatternPuzzle(
      mode: _PatternMode.oddOneOut,
      prompt: 'Tap the number that breaks the pattern',
      sequence: seq.map((n) => _PatternItem(text: '$n')).toList(),
      options: seq.map((n) => _PatternItem(text: '$n')).toList(),
      correctOptionIndex: oddIdx,
    );
  }

  Future<void> _onSelectOption(int idx) async {
    if (idx == _puzzle.correctOptionIndex) {
      HapticFeedback.mediumImpact();
      final next = _solvedCount + 1;
      widget.onProgressChanged({'solvedCount': next});
      if (next >= widget.config.count) {
        await Future.delayed(const Duration(milliseconds: 250));
        if (!mounted) return;
        widget.onCompleted({'mistakes': _mistakes});
      } else {
        setState(() {
          _solvedCount = next;
          _wrongOption = null;
          _puzzle = _generatePuzzle();
        });
      }
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _mistakes++;
        _wrongOption = idx;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.config.count;
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Puzzle ${_solvedCount + 1} of $total',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              widget.config.difficulty.label,
              style: TextStyle(color: accent, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: (_solvedCount / total).clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: RizeColors.borderSubtle,
            valueColor: AlwaysStoppedAnimation(accent),
          ),
        ),
        const SizedBox(height: 22),
        RizeCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                _puzzle.prompt,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: _puzzle.sequence.map((item) {
                  return Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: item.isMissingSlot
                          ? accent.withValues(alpha: 0.16)
                          : RizeColors.bgSecondary,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: item.isMissingSlot ? accent : RizeColors.borderSubtle,
                        width: item.isMissingSlot ? 2 : 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: _buildItemContent(item, accent),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        if (_wrongOption != null) ...[
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'Not quite — inspect the pattern carefully.',
              style: TextStyle(color: RizeColors.error, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.55,
            ),
            itemCount: _puzzle.options.length,
            itemBuilder: (context, idx) {
              final opt = _puzzle.options[idx];
              final isWrong = _wrongOption == idx;
              return RizeCard(
                onTap: () => _onSelectOption(idx),
                borderColor: isWrong ? RizeColors.error : null,
                child: Center(
                  child: _buildItemContent(opt, Colors.white, fontSize: 22, iconSize: 34),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildItemContent(
    _PatternItem item,
    Color defaultColor, {
    double fontSize = 18,
    double iconSize = 28,
  }) {
    if (item.icon != null) {
      return AnimatedRotation(
        turns: item.turns,
        duration: const Duration(milliseconds: 200),
        child: Icon(item.icon, color: item.color ?? defaultColor, size: iconSize),
      );
    }
    return Text(
      item.text ?? '',
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        color: item.isMissingSlot ? defaultColor : Colors.white,
      ),
    );
  }
}

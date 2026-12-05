import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/challenge_engine.dart';

class MemoryChallengeWidget extends StatefulWidget {
  final ChallengeConfig config;
  final Map<String, dynamic> initialProgress;
  final ChallengeProgressCallback onProgressChanged;
  final ChallengeCompletionCallback onCompleted;

  const MemoryChallengeWidget({
    super.key,
    required this.config,
    required this.initialProgress,
    required this.onProgressChanged,
    required this.onCompleted,
  });

  @override
  State<MemoryChallengeWidget> createState() => _MemoryChallengeWidgetState();
}

class _MemoryChallengeWidgetState extends State<MemoryChallengeWidget> {
  final Random _rng = Random();

  static const _tileColors = [
    Color(0xFFA78BFA),
    Color(0xFF38BDF8),
    Color(0xFF39D98A),
    Color(0xFFFFB547),
    Color(0xFFFF5C70),
    Color(0xFFF472B6),
    Color(0xFF818CF8),
    Color(0xFF2DD4BF),
    Color(0xFFFB923C),
    Color(0xFFC084FC),
    Color(0xFF60A5FA),
    Color(0xFF4ADE80),
    Color(0xFFFACC15),
    Color(0xFFF87171),
    Color(0xFFE879F9),
    Color(0xFF22D3EE),
  ];

  late int _completedRounds;
  late List<int> _sequence;
  int _inputIndex = 0;
  int? _activeTile;
  bool _isShowingSequence = true;
  bool _hasError = false;
  int _mistakes = 0;

  int get _gridSize =>
      (widget.config.difficulty == ChallengeDifficulty.hard ||
              widget.config.difficulty == ChallengeDifficulty.extreme)
          ? 4
          : 3;

  int get _tileCount => _gridSize * _gridSize;

  int get _sequenceLengthForRound {
    final base = switch (widget.config.difficulty) {
      ChallengeDifficulty.easy => 3,
      ChallengeDifficulty.medium => 4,
      ChallengeDifficulty.hard => 4,
      ChallengeDifficulty.extreme => 5,
    };
    return base + _completedRounds;
  }

  @override
  void initState() {
    super.initState();
    _completedRounds = (widget.initialProgress['completedRounds'] as num?)?.toInt() ?? 0;
    _startRound();
  }

  void _startRound() {
    final len = _sequenceLengthForRound;
    _sequence = List.generate(len, (_) => _rng.nextInt(_tileCount));
    _inputIndex = 0;
    _hasError = false;
    _playSequence();
  }

  Future<void> _playSequence() async {
    setState(() {
      _isShowingSequence = true;
      _activeTile = null;
      _inputIndex = 0;
    });
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    final stepDelayMs = switch (widget.config.difficulty) {
      ChallengeDifficulty.easy => 520,
      ChallengeDifficulty.medium => 430,
      ChallengeDifficulty.hard => 360,
      ChallengeDifficulty.extreme => 290,
    };

    for (final tile in _sequence) {
      if (!mounted) return;
      setState(() => _activeTile = tile);
      HapticFeedback.selectionClick();
      await Future.delayed(Duration(milliseconds: stepDelayMs));
      if (!mounted) return;
      setState(() => _activeTile = null);
      await Future.delayed(const Duration(milliseconds: 140));
    }

    if (!mounted) return;
    setState(() {
      _isShowingSequence = false;
      _activeTile = null;
    });
  }

  Future<void> _onTileTap(int index) async {
    if (_isShowingSequence) return;

    setState(() {
      _activeTile = index;
      _hasError = false;
    });
    HapticFeedback.lightImpact();

    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted && _activeTile == index && !_isShowingSequence) {
        setState(() => _activeTile = null);
      }
    });

    if (_sequence[_inputIndex] == index) {
      _inputIndex++;
      if (_inputIndex >= _sequence.length) {
        HapticFeedback.mediumImpact();
        final nextDone = _completedRounds + 1;
        widget.onProgressChanged({'completedRounds': nextDone});
        if (nextDone >= widget.config.count) {
          await Future.delayed(const Duration(milliseconds: 280));
          if (!mounted) return;
          widget.onCompleted({'mistakes': _mistakes});
        } else {
          setState(() => _completedRounds = nextDone);
          await Future.delayed(const Duration(milliseconds: 450));
          if (mounted) _startRound();
        }
      }
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _mistakes++;
        _hasError = true;
      });
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) _playSequence();
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalRounds = widget.config.count;
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Round ${_completedRounds + 1} of $totalRounds',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              _isShowingSequence
                  ? 'Watch carefully...'
                  : 'Your turn ($_inputIndex/${_sequence.length})',
              style: TextStyle(
                color: _hasError
                    ? RizeColors.error
                    : (_isShowingSequence ? RizeColors.warning : RizeColors.success),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: (_completedRounds / totalRounds).clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: RizeColors.borderSubtle,
            valueColor: AlwaysStoppedAnimation(accent),
          ),
        ),
        const SizedBox(height: 22),
        if (_hasError)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Wrong tile! Replaying sequence...',
              style: TextStyle(color: RizeColors.error, fontWeight: FontWeight.w600),
            ),
          ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _gridSize,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: _tileCount,
                itemBuilder: (context, idx) {
                  final lit = _activeTile == idx;
                  final tileColor = _tileColors[idx % _tileColors.length];
                  return GestureDetector(
                    onTap: () => _onTileTap(idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      decoration: BoxDecoration(
                        color: lit
                            ? tileColor
                            : tileColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: lit ? Colors.white : tileColor.withValues(alpha: 0.45),
                          width: lit ? 2.5 : 1.2,
                        ),
                        boxShadow: lit
                            ? [
                                BoxShadow(
                                  color: tileColor.withValues(alpha: 0.55),
                                  blurRadius: 18,
                                  spreadRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: AnimatedScale(
                          scale: lit ? 1.15 : 1.0,
                          duration: const Duration(milliseconds: 120),
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: lit
                                  ? Colors.white
                                  : tileColor.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: _isShowingSequence ? null : _playSequence,
          icon: const Icon(Icons.replay_rounded),
          label: const Text('Replay Sequence'),
        ),
      ],
    );
  }
}

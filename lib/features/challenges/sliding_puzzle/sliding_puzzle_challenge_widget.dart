import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/challenge_engine.dart';

class SlidingPuzzleChallengeWidget extends StatefulWidget {
  final ChallengeConfig config;
  final Map<String, dynamic> initialProgress;
  final ChallengeProgressCallback onProgressChanged;
  final ChallengeCompletionCallback onCompleted;

  const SlidingPuzzleChallengeWidget({
    super.key,
    required this.config,
    required this.initialProgress,
    required this.onProgressChanged,
    required this.onCompleted,
  });

  @override
  State<SlidingPuzzleChallengeWidget> createState() =>
      _SlidingPuzzleChallengeWidgetState();
}

class _SlidingPuzzleChallengeWidgetState extends State<SlidingPuzzleChallengeWidget> {
  final Random _rng = Random();
  late List<int> _tiles; // 0 represents empty space
  late int _completedGrids;
  int _moves = 0;
  bool _solvedAnim = false;

  int get _gridSize =>
      (widget.config.difficulty == ChallengeDifficulty.hard ||
              widget.config.difficulty == ChallengeDifficulty.extreme)
          ? 4
          : 3;

  int get _totalCells => _gridSize * _gridSize;

  @override
  void initState() {
    super.initState();
    _completedGrids = (widget.initialProgress['completedGrids'] as num?)?.toInt() ?? 0;
    final savedBoard = widget.initialProgress['board'] as List<dynamic>?;
    if (savedBoard != null && savedBoard.length == _totalCells) {
      _tiles = savedBoard.map((e) => (e as num).toInt()).toList();
      _moves = (widget.initialProgress['moves'] as num?)?.toInt() ?? 0;
    } else {
      _tiles = _generateSolvableBoard();
      _persist();
    }
  }

  List<int> _generateSolvableBoard() {
    final board = List.generate(_totalCells, (i) => (i + 1) % _totalCells);
    var emptyIdx = _totalCells - 1;
    var prevEmpty = -1;

    final shuffleSteps = switch (widget.config.difficulty) {
      ChallengeDifficulty.easy => 14,
      ChallengeDifficulty.medium => 38,
      ChallengeDifficulty.hard => 48,
      ChallengeDifficulty.extreme => 72,
    };

    for (var s = 0; s < shuffleSteps; s++) {
      final neighbors = _neighborsOf(emptyIdx).where((n) => n != prevEmpty).toList();
      final pick = neighbors[_rng.nextInt(neighbors.length)];
      board[emptyIdx] = board[pick];
      board[pick] = 0;
      prevEmpty = emptyIdx;
      emptyIdx = pick;
    }

    if (_isSolved(board)) {
      // Ensure at least one valid move away from solved
      final neighbors = _neighborsOf(emptyIdx);
      final pick = neighbors.first;
      board[emptyIdx] = board[pick];
      board[pick] = 0;
    }
    return board;
  }

  List<int> _neighborsOf(int idx) {
    final r = idx ~/ _gridSize;
    final c = idx % _gridSize;
    final out = <int>[];
    if (r > 0) out.add((r - 1) * _gridSize + c);
    if (r < _gridSize - 1) out.add((r + 1) * _gridSize + c);
    if (c > 0) out.add(r * _gridSize + (c - 1));
    if (c < _gridSize - 1) out.add(r * _gridSize + (c + 1));
    return out;
  }

  bool _isSolved(List<int> board) {
    for (var i = 0; i < board.length - 1; i++) {
      if (board[i] != i + 1) return false;
    }
    return board.last == 0;
  }

  void _persist() {
    widget.onProgressChanged({
      'completedGrids': _completedGrids,
      'board': _tiles,
      'moves': _moves,
    });
  }

  Future<void> _onTileTap(int index) async {
    if (_solvedAnim) return;
    final emptyIdx = _tiles.indexOf(0);
    final neighbors = _neighborsOf(emptyIdx);
    if (!neighbors.contains(index)) return;

    HapticFeedback.selectionClick();
    setState(() {
      _tiles[emptyIdx] = _tiles[index];
      _tiles[index] = 0;
      _moves++;
    });
    _persist();

    if (_isSolved(_tiles)) {
      HapticFeedback.mediumImpact();
      setState(() => _solvedAnim = true);
      await Future.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;
      final nextDone = _completedGrids + 1;
      if (nextDone >= widget.config.count) {
        widget.onCompleted({'moves': _moves});
      } else {
        setState(() {
          _completedGrids = nextDone;
          _moves = 0;
          _solvedAnim = false;
          _tiles = _generateSolvableBoard();
        });
        _persist();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Puzzle ${_completedGrids + 1} of ${widget.config.count} ($_gridSize×$_gridSize)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Moves: $_moves',
              style: TextStyle(color: accent, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Slide tiles into ascending order leaving the bottom-right slot open.',
          style: TextStyle(color: RizeColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 18),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: RizeColors.bgSecondary,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _solvedAnim ? RizeColors.success : RizeColors.borderSubtle,
                    width: _solvedAnim ? 2 : 1,
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cellSize = constraints.maxWidth / _gridSize;
                    return Stack(
                      children: [
                        for (var idx = 0; idx < _tiles.length; idx++)
                          if (_tiles[idx] != 0)
                            _buildAnimatedTile(
                              tileValue: _tiles[idx],
                              gridIndex: idx,
                              cellSize: cellSize,
                              accent: accent,
                            ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        if (_solvedAnim)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Puzzle Solved!',
              style: TextStyle(
                color: RizeColors.success,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAnimatedTile({
    required int tileValue,
    required int gridIndex,
    required double cellSize,
    required Color accent,
  }) {
    final row = gridIndex ~/ _gridSize;
    final col = gridIndex % _gridSize;
    final inCorrectPlace = tileValue == gridIndex + 1;

    return AnimatedPositioned(
      key: ValueKey('tile_$tileValue'),
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      left: col * cellSize + 4,
      top: row * cellSize + 4,
      width: cellSize - 8,
      height: cellSize - 8,
      child: Material(
        color: _solvedAnim
            ? RizeColors.success.withValues(alpha: 0.25)
            : (inCorrectPlace
                ? accent.withValues(alpha: 0.22)
                : RizeColors.cardBg),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => _onTileTap(gridIndex),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _solvedAnim
                    ? RizeColors.success
                    : (inCorrectPlace ? accent : RizeColors.borderSubtle),
                width: inCorrectPlace ? 1.6 : 1,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              '$tileValue',
              style: TextStyle(
                fontSize: _gridSize == 4 ? 22 : 28,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/challenge_engine.dart';
import 'package:rize/shared/widgets/rize_card.dart';

class _MathProblem {
  final String expression;
  final int answer;

  const _MathProblem({required this.expression, required this.answer});
}

class MathChallengeWidget extends StatefulWidget {
  final ChallengeConfig config;
  final Map<String, dynamic> initialProgress;
  final ChallengeProgressCallback onProgressChanged;
  final ChallengeCompletionCallback onCompleted;

  const MathChallengeWidget({
    super.key,
    required this.config,
    required this.initialProgress,
    required this.onProgressChanged,
    required this.onCompleted,
  });

  @override
  State<MathChallengeWidget> createState() => _MathChallengeWidgetState();
}

class _MathChallengeWidgetState extends State<MathChallengeWidget> {
  final Random _rng = Random();
  final Set<String> _asked = {};

  late int _solvedCount;
  late _MathProblem _problem;
  String _input = '';
  bool _showError = false;
  bool _showSuccess = false;
  int _wrongAttempts = 0;

  @override
  void initState() {
    super.initState();
    _solvedCount = (widget.initialProgress['solvedCount'] as num?)?.toInt() ?? 0;
    final savedExpr = widget.initialProgress['expression'] as String?;
    final savedAns = (widget.initialProgress['answer'] as num?)?.toInt();
    if (savedExpr != null && savedAns != null) {
      _problem = _MathProblem(expression: savedExpr, answer: savedAns);
      _asked.add(savedExpr);
    } else {
      _problem = _generateUniqueProblem();
      _persistProgress();
    }
  }

  _MathProblem _generateUniqueProblem() {
    for (var attempt = 0; attempt < 40; attempt++) {
      final p = _createProblemForDifficulty(widget.config.difficulty);
      if (!_asked.contains(p.expression)) {
        _asked.add(p.expression);
        return p;
      }
    }
    final fallback = _createProblemForDifficulty(widget.config.difficulty);
    _asked.add(fallback.expression);
    return fallback;
  }

  _MathProblem _createProblemForDifficulty(ChallengeDifficulty diff) {
    switch (diff) {
      case ChallengeDifficulty.easy:
        final op = _rng.nextInt(3);
        if (op == 0) {
          final a = 11 + _rng.nextInt(45);
          final b = 12 + _rng.nextInt(45);
          return _MathProblem(expression: '$a + $b', answer: a + b);
        } else if (op == 1) {
          final b = 10 + _rng.nextInt(35);
          final a = b + 5 + _rng.nextInt(45);
          return _MathProblem(expression: '$a - $b', answer: a - b);
        } else {
          final a = 3 + _rng.nextInt(9);
          final b = 4 + _rng.nextInt(9);
          return _MathProblem(expression: '$a × $b', answer: a * b);
        }

      case ChallengeDifficulty.medium:
        final op = _rng.nextInt(3);
        if (op == 0) {
          final a = 12 + _rng.nextInt(22);
          final b = 11 + _rng.nextInt(14);
          return _MathProblem(expression: '$a × $b', answer: a * b);
        } else if (op == 1) {
          final divisor = 4 + _rng.nextInt(12);
          final quotient = 7 + _rng.nextInt(21);
          final dividend = divisor * quotient;
          return _MathProblem(expression: '$dividend ÷ $divisor', answer: quotient);
        } else {
          final a = 6 + _rng.nextInt(14);
          final b = 3 + _rng.nextInt(9);
          final c = 12 + _rng.nextInt(35);
          return _MathProblem(expression: '($a × $b) + $c', answer: (a * b) + c);
        }

      case ChallengeDifficulty.hard:
        final op = _rng.nextInt(3);
        if (op == 0) {
          final a = 16 + _rng.nextInt(26);
          final b = 12 + _rng.nextInt(19);
          final c = 18 + _rng.nextInt(60);
          return _MathProblem(expression: '($a × $b) - $c', answer: (a * b) - c);
        } else if (op == 1) {
          final a = 14 + _rng.nextInt(22);
          final b = 11 + _rng.nextInt(15);
          final c = 25 + _rng.nextInt(80);
          return _MathProblem(expression: '($a × $b) + $c', answer: (a * b) + c);
        } else {
          final div = 6 + _rng.nextInt(11);
          final q = 14 + _rng.nextInt(22);
          final c = 15 + _rng.nextInt(40);
          return _MathProblem(expression: '(${div * q} ÷ $div) × $c', answer: q * c);
        }

      case ChallengeDifficulty.extreme:
        final a = 21 + _rng.nextInt(35);
        final b = 13 + _rng.nextInt(19);
        final div = 4 + _rng.nextInt(9);
        final q = 12 + _rng.nextInt(24);
        final d = 15 + _rng.nextInt(55);
        if (_rng.nextBool()) {
          return _MathProblem(
            expression: '($a × $b) + (${div * q} ÷ $div) - $d',
            answer: (a * b) + q - d,
          );
        } else {
          return _MathProblem(
            expression: '($a × $b) - ($q × $div) + $d',
            answer: (a * b) - (q * div) + d,
          );
        }
    }
  }

  void _persistProgress() {
    widget.onProgressChanged({
      'solvedCount': _solvedCount,
      'expression': _problem.expression,
      'answer': _problem.answer,
    });
  }

  void _onKeyTap(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      _showError = false;
      if (_input.length < 7) {
        _input += key;
      }
    });
  }

  void _onToggleSign() {
    HapticFeedback.selectionClick();
    setState(() {
      _showError = false;
      if (_input.startsWith('-')) {
        _input = _input.substring(1);
      } else if (_input.isNotEmpty) {
        _input = '-$_input';
      } else {
        _input = '-';
      }
    });
  }

  void _onBackspace() {
    HapticFeedback.selectionClick();
    if (_input.isEmpty) return;
    setState(() {
      _showError = false;
      _input = _input.substring(0, _input.length - 1);
    });
  }

  Future<void> _onSubmit() async {
    final parsed = int.tryParse(_input);
    if (parsed == null) return;

    if (parsed == _problem.answer) {
      HapticFeedback.mediumImpact();
      final nextSolved = _solvedCount + 1;
      if (nextSolved >= widget.config.count) {
        setState(() {
          _solvedCount = nextSolved;
          _showSuccess = true;
        });
        await Future.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;
        widget.onCompleted({'wrongAttempts': _wrongAttempts});
      } else {
        setState(() {
          _solvedCount = nextSolved;
          _input = '';
          _showSuccess = true;
          _problem = _generateUniqueProblem();
        });
        _persistProgress();
        Future.delayed(const Duration(milliseconds: 450), () {
          if (mounted) setState(() => _showSuccess = false);
        });
      }
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _wrongAttempts++;
        _showError = true;
        _input = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final total = widget.config.count;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Question ${(_solvedCount + 1).clamp(1, total)} of $total',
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
        const SizedBox(height: 20),
        RizeCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          borderColor: _showError
              ? RizeColors.error
              : (_showSuccess ? RizeColors.success : null),
          child: Column(
            children: [
              Text(
                '${_problem.expression} = ?',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: RizeColors.bgSecondary,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _showError
                        ? RizeColors.error
                        : (_showSuccess ? RizeColors.success : RizeColors.borderSubtle),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  _input.isEmpty ? 'Enter answer' : _input,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: _input.isEmpty ? RizeColors.textSecondary : Colors.white,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              if (_showError) ...[
                const SizedBox(height: 10),
                const Text(
                  'Incorrect answer — try again',
                  style: TextStyle(color: RizeColors.error, fontWeight: FontWeight.w600),
                ),
              ] else if (_showSuccess) ...[
                const SizedBox(height: 10),
                const Text(
                  'Correct!',
                  style: TextStyle(color: RizeColors.success, fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Column(
            children: [
              for (final row in const [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
              ]) ...[
                Expanded(
                  child: Row(
                    children: [
                      for (var i = 0; i < row.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: _KeypadButton(
                            label: row[i],
                            onTap: () => _onKeyTap(row[i]),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: _KeypadButton(
                        label: '±',
                        onTap: _onToggleSign,
                        isSecondary: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _KeypadButton(
                        label: '0',
                        onTap: () => _onKeyTap('0'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _KeypadButton(
                        icon: Icons.backspace_outlined,
                        onTap: _onBackspace,
                        isSecondary: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: _input.isEmpty || _input == '-' ? null : _onSubmit,
            icon: const Icon(Icons.check_rounded),
            label: const Text(
              'SUBMIT ANSWER',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool isSecondary;

  const _KeypadButton({
    this.label,
    this.icon,
    required this.onTap,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSecondary ? RizeColors.bgSecondary : RizeColors.cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: RizeColors.borderSubtle),
          ),
          alignment: Alignment.center,
          child: icon != null
              ? Icon(icon, color: Colors.white, size: 22)
              : Text(
                  label ?? '',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}

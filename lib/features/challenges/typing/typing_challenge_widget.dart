import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/challenge_passages.dart';
import 'package:rize/core/services/native_alarm_bridge.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/challenge_engine.dart';
import 'package:rize/shared/widgets/rize_card.dart';

class TypingChallengeWidget extends StatefulWidget {
  final ChallengeConfig config;
  final Map<String, dynamic> initialProgress;
  final ChallengeProgressCallback onProgressChanged;
  final ChallengeCompletionCallback onCompleted;
  final bool? forceBuiltInKeyboard;

  const TypingChallengeWidget({
    super.key,
    required this.config,
    required this.initialProgress,
    required this.onProgressChanged,
    required this.onCompleted,
    this.forceBuiltInKeyboard,
  });

  @override
  State<TypingChallengeWidget> createState() => _TypingChallengeWidgetState();
}

class _TypingChallengeWidgetState extends State<TypingChallengeWidget>
    with WidgetsBindingObserver {
  final Random _rng = Random();
  final NativeAlarmBridge _bridge = NativeAlarmBridge();
  late final TextEditingController _controller;

  late String _targetPassage;
  late int _completedPassages;
  int _totalKeystrokes = 0;
  int _mistakeKeystrokes = 0;
  String _previousText = '';
  String? _errorBanner;
  bool _isDeviceLocked = false;
  bool _shiftOn = true;
  bool _capsLock = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _completedPassages =
        (widget.initialProgress['completedPassages'] as num?)?.toInt() ?? 0;
    final savedPassage = widget.initialProgress['passage'] as String?;
    final savedTyped = widget.initialProgress['typedText'] as String? ?? '';
    _totalKeystrokes =
        (widget.initialProgress['totalKeystrokes'] as num?)?.toInt() ?? 0;
    _mistakeKeystrokes =
        (widget.initialProgress['mistakeKeystrokes'] as num?)?.toInt() ?? 0;

    _targetPassage = savedPassage ?? _pickPassage();
    _previousText = savedTyped;
    _controller = TextEditingController(text: savedTyped);
    _shiftOn = _shouldAutoShift(savedTyped);

    if (savedPassage == null) {
      _persist();
    } else if (savedTyped.trimRight() == _targetPassage &&
        _accuracy >= widget.config.accuracyThreshold) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _evaluateCompletion(savedTyped);
      });
    }

    _refreshLockState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshLockState();
    }
  }

  Future<void> _refreshLockState() async {
    if (widget.forceBuiltInKeyboard != null) {
      if (mounted) {
        setState(() => _isDeviceLocked = widget.forceBuiltInKeyboard!);
      }
      return;
    }
    final locked = await _bridge.isDeviceLocked();
    if (mounted && locked != _isDeviceLocked) {
      setState(() => _isDeviceLocked = locked);
    }
  }

  Future<void> _unlockForSystemKeyboard() async {
    final unlocked = await _bridge.requestUnlockPhone();
    if (!mounted) return;
    if (unlocked) {
      setState(() => _isDeviceLocked = false);
    } else {
      await _refreshLockState();
    }
  }

  bool _shouldAutoShift(String text) {
    if (text.isEmpty) return true;
    final trimmed = text.trimRight();
    if (trimmed.isEmpty) return true;
    final last = trimmed[trimmed.length - 1];
    return text.endsWith(' ') && (last == '.' || last == '!' || last == '?');
  }

  String _pickPassage() {
    final pool = switch (widget.config.difficulty) {
      ChallengeDifficulty.easy => ChallengePassages.shortPassages,
      ChallengeDifficulty.medium => ChallengePassages.mediumPassages,
      ChallengeDifficulty.hard ||
      ChallengeDifficulty.extreme =>
        ChallengePassages.longPassages,
    };
    return pool[_rng.nextInt(pool.length)];
  }

  double get _accuracy {
    if (_totalKeystrokes == 0) return 100.0;
    final acc =
        ((_totalKeystrokes - _mistakeKeystrokes) / _totalKeystrokes) * 100.0;
    return acc.clamp(0.0, 100.0);
  }

  void _persist() {
    widget.onProgressChanged({
      'completedPassages': _completedPassages,
      'passage': _targetPassage,
      'typedText': _controller.text,
      'totalKeystrokes': _totalKeystrokes,
      'mistakeKeystrokes': _mistakeKeystrokes,
    });
  }

  void _appendFromBuiltInKeyboard(String ch) {
    HapticFeedback.selectionClick();
    final charToInsert = (_shiftOn || _capsLock) ? ch.toUpperCase() : ch;
    final updated = _controller.text + charToInsert;
    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
    _onChanged(updated);
    if (mounted) {
      setState(() {
        if (!_capsLock) {
          _shiftOn = _shouldAutoShift(_controller.text);
        }
      });
    }
  }

  void _backspaceFromBuiltInKeyboard() {
    HapticFeedback.selectionClick();
    final current = _controller.text;
    if (current.isEmpty) return;
    final updated = current.substring(0, current.length - 1);
    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
    _onChanged(updated);
    if (mounted && !_capsLock) {
      setState(() => _shiftOn = _shouldAutoShift(_controller.text));
    }
  }

  void _toggleShift() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_capsLock) {
        _capsLock = false;
        _shiftOn = false;
      } else if (_shiftOn) {
        _capsLock = true;
      } else {
        _shiftOn = true;
      }
    });
  }

  void _onChanged(String value) {
    if (value.length > _previousText.length) {
      final addedCount = value.length - _previousText.length;
      for (var i = 0; i < addedCount; i++) {
        final idx = _previousText.length + i;
        _totalKeystrokes++;
        if (idx >= _targetPassage.length || value[idx] != _targetPassage[idx]) {
          _mistakeKeystrokes++;
          HapticFeedback.lightImpact();
        }
      }
    }
    _previousText = value;
    setState(() {
      _errorBanner = null;
    });
    _persist();

    if (value.trimRight() == _targetPassage) {
      _evaluateCompletion(_targetPassage);
      return;
    }

    if (value.length >= _targetPassage.length) {
      _evaluateCompletion(value);
    }
  }

  void _evaluateCompletion(String value) {
    final normalized = value.trimRight();
    if (normalized != _targetPassage) {
      setState(() {
        _errorBanner =
            'Fix the highlighted mistakes to match exact punctuation and capitalization.';
      });
      return;
    }

    final threshold = widget.config.accuracyThreshold;
    if (_accuracy < threshold) {
      HapticFeedback.heavyImpact();
      setState(() {
        _errorBanner =
            'Accuracy ${_accuracy.toStringAsFixed(0)}% is below required $threshold%. Resetting passage.';
        _controller.clear();
        _previousText = '';
        _totalKeystrokes = 0;
        _mistakeKeystrokes = 0;
        _targetPassage = _pickPassage();
        _shiftOn = true;
      });
      _persist();
      return;
    }

    HapticFeedback.mediumImpact();
    final nextDone = _completedPassages + 1;
    if (nextDone >= widget.config.count) {
      widget.onCompleted({'accuracy': _accuracy.round()});
    } else {
      setState(() {
        _completedPassages = nextDone;
        _controller.clear();
        _previousText = '';
        _totalKeystrokes = 0;
        _mistakeKeystrokes = 0;
        _targetPassage = _pickPassage();
        _shiftOn = true;
      });
      _persist();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typed = _controller.text;
    final progress = _targetPassage.isEmpty
        ? 0.0
        : (typed.length / _targetPassage.length).clamp(0.0, 1.0);
    final threshold = widget.config.accuracyThreshold;
    final acc = _accuracy;
    final useBuiltIn = widget.forceBuiltInKeyboard ?? _isDeviceLocked;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Passage ${_completedPassages + 1} of ${widget.config.count}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Accuracy: ${acc.toStringAsFixed(0)}% (min $threshold%)',
              style: TextStyle(
                color: acc >= threshold ? RizeColors.success : RizeColors.warning,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: RizeColors.borderSubtle,
            valueColor:
                AlwaysStoppedAnimation(Theme.of(context).colorScheme.primary),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RizeCard(
                  padding: const EdgeInsets.all(16),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 17,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                      ),
                      children: List.generate(_targetPassage.length, (i) {
                        final expectedChar = _targetPassage[i];
                        if (i < typed.length) {
                          final match = typed[i] == expectedChar;
                          return TextSpan(
                            text: expectedChar,
                            style: TextStyle(
                              color:
                                  match ? RizeColors.success : RizeColors.error,
                              backgroundColor: match
                                  ? Colors.transparent
                                  : RizeColors.error.withValues(alpha: 0.2),
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        }
                        final isCursor = i == typed.length;
                        return TextSpan(
                          text: expectedChar,
                          style: TextStyle(
                            color: isCursor
                                ? Theme.of(context).colorScheme.onSurface
                                : RizeColors.textSecondary,
                            decoration:
                                isCursor ? TextDecoration.underline : null,
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                if (_errorBanner != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorBanner!,
                    style: const TextStyle(
                      color: RizeColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (useBuiltIn) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: RizeColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Phone locked — using built-in keyboard',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: RizeColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _unlockForSystemKeyboard,
                        child: const Text(
                          'Unlock',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: _controller,
                  readOnly: useBuiltIn,
                  showCursor: true,
                  onChanged: useBuiltIn ? null : _onChanged,
                  maxLines: useBuiltIn ? 2 : 3,
                  minLines: 1,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(
                    fontSize: 15.5,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: useBuiltIn
                        ? 'Use the keyboard below to type...'
                        : 'Type the exact passage above...',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (useBuiltIn) ...[
          const SizedBox(height: 8),
          _BuiltInLockKeyboard(
            uppercase: _shiftOn || _capsLock,
            capsLock: _capsLock,
            onChar: _appendFromBuiltInKeyboard,
            onBackspace: _backspaceFromBuiltInKeyboard,
            onShift: _toggleShift,
          ),
        ],
      ],
    );
  }
}

class _BuiltInLockKeyboard extends StatelessWidget {
  final bool uppercase;
  final bool capsLock;
  final ValueChanged<String> onChar;
  final VoidCallback onBackspace;
  final VoidCallback onShift;

  const _BuiltInLockKeyboard({
    required this.uppercase,
    required this.capsLock,
    required this.onChar,
    required this.onBackspace,
    required this.onShift,
  });

  static const _row1 = ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'];
  static const _row2 = ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'];
  static const _row3 = ['z', 'x', 'c', 'v', 'b', 'n', 'm'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
      decoration: BoxDecoration(
        color: const Color(0xFF141418),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF282830)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildCharRow(_row1),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _buildCharRow(_row2),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 14,
                child: _KeyButton(
                  label: capsLock ? '⇪' : '⇧',
                  highlighted: uppercase || capsLock,
                  accentColor: scheme.primary,
                  onTap: onShift,
                ),
              ),
              ..._row3.map(
                (k) => Expanded(
                  flex: 10,
                  child: _KeyButton(
                    label: uppercase ? k.toUpperCase() : k,
                    onTap: () => onChar(k),
                  ),
                ),
              ),
              Expanded(
                flex: 14,
                child: _KeyButton(
                  icon: Icons.backspace_outlined,
                  onTap: onBackspace,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 12,
                child: _KeyButton(label: ',', onTap: () => onChar(',')),
              ),
              Expanded(
                flex: 12,
                child: _KeyButton(label: ';', onTap: () => onChar(';')),
              ),
              Expanded(
                flex: 46,
                child: _KeyButton(
                  label: 'space',
                  fontSize: 13.5,
                  onTap: () => onChar(' '),
                ),
              ),
              Expanded(
                flex: 12,
                child: _KeyButton(label: '.', onTap: () => onChar('.')),
              ),
              Expanded(
                flex: 12,
                child: _KeyButton(label: "'", onTap: () => onChar("'")),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCharRow(List<String> keys) {
    return Row(
      children: keys
          .map(
            (k) => Expanded(
              child: _KeyButton(
                label: uppercase ? k.toUpperCase() : k,
                onTap: () => onChar(k),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _KeyButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final bool highlighted;
  final Color? accentColor;
  final double fontSize;
  final VoidCallback onTap;

  const _KeyButton({
    this.label,
    this.icon,
    this.highlighted = false,
    this.accentColor,
    this.fontSize = 17,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = highlighted
        ? (accentColor ?? RizeColors.accentPrimary)
        : const Color(0xFF26262E);
    final fg = highlighted ? Colors.black : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.5),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 44,
            child: Center(
              child: icon != null
                  ? Icon(icon, size: 18, color: fg)
                  : Text(
                      label ?? '',
                      style: TextStyle(
                        color: fg,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

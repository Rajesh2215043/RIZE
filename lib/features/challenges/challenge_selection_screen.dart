import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/challenge_runner_screen.dart';
import 'package:rize/features/challenges/qr/qr_manager_screen.dart';
import 'package:rize/shared/widgets/rize_card.dart';

class ChallengeSelectionScreen extends ConsumerStatefulWidget {
  final ChallengeConfig? initialConfig;
  final bool selectionMode;

  const ChallengeSelectionScreen({
    super.key,
    this.initialConfig,
    this.selectionMode = false,
  });

  @override
  ConsumerState<ChallengeSelectionScreen> createState() =>
      _ChallengeSelectionScreenState();
}

class _ChallengeSelectionScreenState
    extends ConsumerState<ChallengeSelectionScreen> {
  late ChallengeType _selectedType;
  late ChallengeDifficulty _difficulty;
  late int _count;
  late int _accuracy;
  String? _selectedQrId;

  @override
  void initState() {
    super.initState();
    final init = widget.initialConfig;
    _selectedType = init?.type ?? ChallengeType.math;
    _difficulty = init?.difficulty ?? ChallengeDifficulty.medium;
    _count = init?.count ?? _selectedType.defaultCount;
    _accuracy = init?.accuracyThreshold ?? 90;
    _selectedQrId = init?.registeredQrId;
  }

  ChallengeConfig get _currentConfig => ChallengeConfig(
        type: _selectedType,
        difficulty: _difficulty,
        count: _count,
        accuracyThreshold: _accuracy,
        registeredQrId: _selectedType == ChallengeType.qr ? _selectedQrId : null,
      );

  IconData _iconFor(ChallengeType type) => switch (type) {
        ChallengeType.math => Icons.calculate_rounded,
        ChallengeType.typing => Icons.keyboard_rounded,
        ChallengeType.memory => Icons.grid_view_rounded,
        ChallengeType.pattern => Icons.auto_awesome_mosaic_rounded,
        ChallengeType.slidingPuzzle => Icons.extension_rounded,
        ChallengeType.shake => Icons.vibration_rounded,
        ChallengeType.qr => Icons.qr_code_scanner_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final qrCodes = ref.watch(qrCodesProvider).value ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.selectionMode ? 'Configure Challenge' : 'Challenge Lab'),
        actions: [
          IconButton(
            tooltip: 'Manage QR Codes',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const QrManagerScreen()),
            ),
            icon: const Icon(Icons.qr_code_2_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Select Challenge Type',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          ...ChallengeType.values.map((type) {
            final selected = type == _selectedType;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RizeCard(
                onTap: () {
                  setState(() {
                    _selectedType = type;
                    _count = type.defaultCount;
                  });
                },
                borderColor: selected ? Theme.of(context).colorScheme.primary : null,
                backgroundColor: selected
                    ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
                    : null,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _iconFor(type),
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(type.title, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(type.subtitle, style: Theme.of(context).textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    if (selected)
                      Icon(
                        Icons.check_circle_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          RizeCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Difficulty', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ChallengeDifficulty.values.map((diff) {
                    return ChoiceChip(
                      label: Text(diff.label),
                      selected: _difficulty == diff,
                      onSelected: (_) => setState(() => _difficulty = diff),
                    );
                  }).toList(),
                ),
                if (_selectedType != ChallengeType.qr) ...[
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedType == ChallengeType.shake
                            ? 'Target Shakes'
                            : (_selectedType == ChallengeType.memory ? 'Rounds' : 'Count'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '$_count',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _count.toDouble(),
                    min: _selectedType.minCount.toDouble(),
                    max: _selectedType.maxCount.toDouble(),
                    divisions: (_selectedType.maxCount - _selectedType.minCount).clamp(1, 100),
                    onChanged: (v) => setState(() => _count = v.round()),
                  ),
                ],
                if (_selectedType == ChallengeType.typing) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Required Accuracy', style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        '$_accuracy%',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _accuracy.toDouble(),
                    min: 70,
                    max: 100,
                    divisions: 6,
                    onChanged: (v) => setState(() => _accuracy = v.round()),
                  ),
                ],
                if (_selectedType == ChallengeType.qr) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Target QR Code', style: Theme.of(context).textTheme.titleMedium),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const QrManagerScreen()),
                        ),
                        child: const Text('Manage'),
                      ),
                    ],
                  ),
                  if (qrCodes.isEmpty)
                    const Text(
                      'No QR codes registered yet. Tap Manage to create or scan one.',
                      style: TextStyle(color: RizeColors.warning, fontSize: 13),
                    )
                  else
                    DropdownButtonFormField<String?>(
                      initialValue: _selectedQrId,
                      decoration: const InputDecoration(),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Any registered QR code'),
                        ),
                        ...qrCodes.map(
                          (q) => DropdownMenuItem<String?>(
                            value: q.id,
                            child: Text('${q.label} (${q.locationName})'),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedQrId = v),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChallengeRunnerScreen(
                          challenges: [_currentConfig],
                          title: 'Practice: ${_selectedType.title}',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Test Now'),
                ),
              ),
              if (widget.selectionMode) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(_currentConfig),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Use Challenge'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

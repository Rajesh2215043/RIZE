import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/challenge_selection_screen.dart';

class AlarmMissionResult {
  final bool randomSelection;
  final bool randomizeOrder;
  final List<ChallengeConfig> challenges;

  const AlarmMissionResult({
    required this.randomSelection,
    required this.randomizeOrder,
    required this.challenges,
  });
}

class _StageItem {
  final int uid;
  final ChallengeConfig config;

  const _StageItem({required this.uid, required this.config});
}

class AlarmMissionScreen extends StatefulWidget {
  final bool initialRandomSelection;
  final bool initialRandomizeOrder;
  final List<ChallengeConfig> initialChallenges;

  const AlarmMissionScreen({
    super.key,
    required this.initialRandomSelection,
    required this.initialRandomizeOrder,
    required this.initialChallenges,
  });

  @override
  State<AlarmMissionScreen> createState() => _AlarmMissionScreenState();
}

class _AlarmMissionScreenState extends State<AlarmMissionScreen> {
  late bool _randomSelection;
  late bool _randomizeOrder;
  late List<_StageItem> _stages;
  int _nextUid = 1;

  @override
  void initState() {
    super.initState();
    _randomSelection = widget.initialRandomSelection;
    _randomizeOrder = widget.initialRandomizeOrder;
    final src = widget.initialChallenges.isEmpty
        ? [const ChallengeConfig(type: ChallengeType.math, count: 3)]
        : widget.initialChallenges;
    _stages = src.map((c) => _StageItem(uid: _nextUid++, config: c)).toList();
  }

  AlarmMissionResult get _result => AlarmMissionResult(
        randomSelection: _randomSelection,
        randomizeOrder: _randomizeOrder,
        challenges: _stages.map((s) => s.config).toList(),
      );

  void _popWithResult() {
    Navigator.of(context).pop(_result);
  }

  IconData _iconFor(ChallengeType type) => switch (type) {
        ChallengeType.math => Icons.calculate_rounded,
        ChallengeType.typing => Icons.keyboard_rounded,
        ChallengeType.memory => Icons.grid_view_rounded,
        ChallengeType.pattern => Icons.auto_awesome_mosaic_rounded,
        ChallengeType.slidingPuzzle => Icons.extension_rounded,
        ChallengeType.shake => Icons.vibration_rounded,
        ChallengeType.qr => Icons.qr_code_scanner_rounded,
      };

  Color _badgeColorFor(ChallengeType type) => switch (type) {
        ChallengeType.math => const Color(0xFF5B5CE6),
        ChallengeType.typing => const Color(0xFF0EA5E9),
        ChallengeType.memory => const Color(0xFF10B981),
        ChallengeType.pattern => const Color(0xFFF59E0B),
        ChallengeType.slidingPuzzle => const Color(0xFFEC4899),
        ChallengeType.shake => const Color(0xFFEF4444),
        ChallengeType.qr => const Color(0xFF8B5CF6),
      };

  Future<void> _configureStage({int? index}) async {
    final initial = index != null ? _stages[index].config : null;
    final configured = await Navigator.of(context).push<ChallengeConfig>(
      MaterialPageRoute(
        builder: (_) => ChallengeSelectionScreen(
          selectionMode: true,
          initialConfig: initial,
        ),
      ),
    );
    if (configured != null && mounted) {
      setState(() {
        if (index != null) {
          _stages[index] =
              _StageItem(uid: _stages[index].uid, config: configured);
        } else {
          _stages.add(_StageItem(uid: _nextUid++, config: configured));
        }
      });
    }
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      var target = newIndex;
      if (target > oldIndex) {
        target -= 1;
      }
      final moved = _stages.removeAt(oldIndex);
      _stages.insert(target, moved);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _popWithResult();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popWithResult,
          ),
          title: const Text('Challenge'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Random challenge',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Pick a different wake-up challenge each morning',
                          style: TextStyle(
                            color: RizeColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch(
                    value: _randomSelection,
                    onChanged: (v) => setState(() => _randomSelection = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: _randomSelection ? 0.45 : 1.0,
              child: IgnorePointer(
                ignoring: _randomSelection,
                child: Column(
                  children: [
                    ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      buildDefaultDragHandles: false,
                      onReorder: _onReorder,
                      proxyDecorator: (child, index, animation) {
                        return AnimatedBuilder(
                          animation: animation,
                          builder: (ctx, c) => Material(
                            color: Colors.transparent,
                            elevation: 6,
                            borderRadius: BorderRadius.circular(18),
                            child: c,
                          ),
                          child: child,
                        );
                      },
                      itemCount: _stages.length,
                      itemBuilder: (ctx, idx) {
                        final stage = _stages[idx];
                        final cfg = stage.config;
                        return Padding(
                          key: ValueKey(stage.uid),
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Material(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              onTap: () => _configureStage(index: idx),
                              borderRadius: BorderRadius.circular(18),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                                child: Row(
                                  children: [
                                    ReorderableDragStartListener(
                                      index: idx,
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 2,
                                          vertical: 4,
                                        ),
                                        child: Icon(
                                          Icons.drag_handle_rounded,
                                          color: RizeColors.textSecondary,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: _badgeColorFor(cfg.type),
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: Icon(
                                        _iconFor(cfg.type),
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            cfg.type.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w600,
                                              color: scheme.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${cfg.summaryLabel} · ${cfg.difficulty.label}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: RizeColors.textSecondary,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_stages.length > 1)
                                      IconButton(
                                        tooltip: 'Remove stage',
                                        onPressed: () => setState(
                                          () => _stages.removeAt(idx),
                                        ),
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 19,
                                          color: RizeColors.textSecondary,
                                        ),
                                      ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: RizeColors.textSecondary,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    if (_stages.length > 1) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Randomize stage order',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            Switch(
                              value: _randomizeOrder,
                              onChanged: (v) =>
                                  setState(() => _randomizeOrder = v),
                            ),
                          ],
                        ),
                      ),
                    ],
                    Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        onTap: () => _configureStage(),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: scheme.outline.withValues(alpha: 0.9),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                color: scheme.onSurface,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Add Challenge',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

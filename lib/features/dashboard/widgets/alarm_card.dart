import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/utils/alarm_calculator.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/challenge_config.dart';

class AlarmCard extends StatelessWidget {
  final AlarmModel alarm;
  final bool use24Hour;
  final ValueChanged<bool> onToggle;
  final ValueChanged<AlarmModel> onQuickUpdate;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onTest;

  const AlarmCard({
    super.key,
    required this.alarm,
    required this.use24Hour,
    required this.onToggle,
    required this.onQuickUpdate,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    this.onTest,
  });

  IconData _challengeIcon(ChallengeType type) => switch (type) {
        ChallengeType.math => Icons.calculate_outlined,
        ChallengeType.typing => Icons.keyboard_outlined,
        ChallengeType.memory => Icons.grid_view_rounded,
        ChallengeType.pattern => Icons.auto_awesome_mosaic_outlined,
        ChallengeType.slidingPuzzle => Icons.extension_outlined,
        ChallengeType.shake => Icons.vibration_rounded,
        ChallengeType.qr => Icons.qr_code_scanner_rounded,
      };

  Future<void> _showActionsSheet(BuildContext context) async {
    final scheme = Theme.of(context).colorScheme;
    final canSkip = alarm.isEnabled && alarm.repeatDays.isNotEmpty;
    final skipping = alarm.isSkippingNext();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit alarm'),
                onTap: () {
                  Navigator.pop(ctx);
                  onEdit();
                },
              ),
              if (canSkip)
                ListTile(
                  leading: Icon(
                    skipping
                        ? Icons.event_available_rounded
                        : Icons.next_plan_outlined,
                    color: skipping ? RizeColors.success : RizeColors.warning,
                  ),
                  title: Text(
                    skipping
                        ? 'Resume next occurrence'
                        : 'Skip next occurrence',
                  ),
                  subtitle: Text(
                    skipping
                        ? 'Restore the upcoming scheduled morning'
                        : 'Skip only the very next ring without disabling',
                    style: const TextStyle(
                      fontSize: 12,
                      color: RizeColors.textSecondary,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (skipping) {
                      onQuickUpdate(alarm.copyWith(clearSkipUntil: true));
                    } else {
                      final next = AlarmCalculator.nextTriggerTime(
                        alarm,
                        ignoreSkip: true,
                      );
                      if (next != null) {
                        onQuickUpdate(
                          alarm.copyWith(
                            skipUntilMillis:
                                next.millisecondsSinceEpoch + 60000,
                          ),
                        );
                      }
                    }
                  },
                ),
              ListTile(
                leading: Icon(
                  alarm.snoozeEnabled
                      ? Icons.snooze_outlined
                      : Icons.snooze_rounded,
                ),
                title: Text(
                  alarm.snoozeEnabled ? 'Turn snooze off' : 'Turn snooze on',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  onQuickUpdate(
                    alarm.copyWith(snoozeEnabled: !alarm.snoozeEnabled),
                  );
                },
              ),
              if (onTest != null)
                ListTile(
                  leading: const Icon(Icons.play_arrow_rounded),
                  title: const Text('Test alarm'),
                  onTap: () {
                    Navigator.pop(ctx);
                    onTest!();
                  },
                ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: RizeColors.error,
                ),
                title: const Text(
                  'Delete alarm',
                  style: TextStyle(color: RizeColors.error),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  onDelete();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final timePart = TimeFormatter.formatTimeParts(
      alarm.hour,
      alarm.minute,
      use24Hour: use24Hour,
    );
    final period = TimeFormatter.formatPeriodLower(alarm.hour);
    final primaryType = alarm.challenges.isNotEmpty
        ? alarm.challenges.first.type
        : ChallengeType.math;
    final challengeLabel = alarm.randomChallengeSelection
        ? 'Random'
        : alarm.challenges.length > 1
            ? '${primaryType.title} +${alarm.challenges.length - 1}'
            : primaryType.title;

    final scheduleLabel = TimeFormatter.formatRepeatDays(alarm.repeatDays);
    final skippingNext = alarm.isSkippingNext();
    final subtitleParts = <String>[
      if (alarm.label.trim().isNotEmpty) alarm.label.trim(),
      '$challengeLabel · ${alarm.primaryDifficulty.label}',
      if (!alarm.snoozeEnabled) 'No snooze',
    ];

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: alarm.isEnabled ? 1.0 : 0.56,
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          onLongPress: () => _showActionsSheet(context),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: isDark
                  ? null
                  : Border.all(color: scheme.outline, width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              scheduleLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: alarm.isEnabled
                                    ? scheme.primary
                                    : RizeColors.textSecondary,
                              ),
                            ),
                          ),
                          if (alarm.isQuickNap) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                'NAP',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                          ],
                          if (skippingNext) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    RizeColors.warning.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                'Skipping next',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: RizeColors.warning,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            timePart,
                            style: TextStyle(
                              fontSize: 33,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.9,
                              color: scheme.onSurface,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (!use24Hour) ...[
                            const SizedBox(width: 6),
                            Text(
                              period,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Icon(
                            alarm.randomChallengeSelection
                                ? Icons.shuffle_rounded
                                : _challengeIcon(primaryType),
                            size: 16,
                            color: RizeColors.textSecondary,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 7),
                            child: Text(
                              '|',
                              style: TextStyle(
                                color: RizeColors.textSecondary
                                    .withValues(alpha: 0.5),
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              subtitleParts.join(' · '),
                              maxLines: 2,
                              softWrap: true,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: RizeColors.textSecondary,
                                fontSize: 13,
                                height: 1.32,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Switch(
                  value: alarm.isEnabled,
                  onChanged: onToggle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/utils/alarm_calculator.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/shared/widgets/rize_card.dart';

class NextAlarmCard extends StatefulWidget {
  final List<AlarmModel> alarms;
  final bool use24Hour;
  final ValueChanged<AlarmModel> onTapAlarm;

  const NextAlarmCard({
    super.key,
    required this.alarms,
    required this.use24Hour,
    required this.onTapAlarm,
  });

  @override
  State<NextAlarmCard> createState() => _NextAlarmCardState();
}

class _NextAlarmCardState extends State<NextAlarmCard> {
  late Timer _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final next = AlarmCalculator.findSoonestAlarm(widget.alarms, now: _now);
    final scheme = Theme.of(context).colorScheme;

    if (next == null) {
      return RizeCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        borderRadius: 20,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: scheme.onSurface.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.alarm_off_rounded,
                color: RizeColors.textSecondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('No Active Wake-Up',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Turn on or create an alarm below.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final alarm = next.alarm;
    final remaining = next.remainingFrom(_now);
    final countdownStr = TimeFormatter.formatCountdown(remaining);
    final timeStr = TimeFormatter.formatFullTime(
      alarm.hour,
      alarm.minute,
      use24Hour: widget.use24Hour,
    );
    final challengeText = alarm.randomChallengeSelection
        ? 'Random'
        : alarm.challenges.map((c) => c.type.title).join(' + ');

    return RizeCard(
      onTap: () => widget.onTapAlarm(alarm),
      borderColor: scheme.primary.withValues(alpha: 0.28),
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.alarm_on_rounded,
              color: scheme.onPrimary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'NEXT • $timeStr',
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        alarm.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: RizeColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Rings in $countdownStr • $challengeText (${alarm.primaryDifficulty.label})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: RizeColors.success,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, color: RizeColors.textSecondary),
        ],
      ),
    );
  }
}

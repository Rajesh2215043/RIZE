import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/sound_catalog.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/alarm_model.dart';

class AlarmSummaryDialog extends StatelessWidget {
  final AlarmModel alarm;
  final bool use24Hour;

  const AlarmSummaryDialog({
    super.key,
    required this.alarm,
    required this.use24Hour,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sound = SoundCatalog.findById(
      alarm.soundId,
      customUri: alarm.customSoundUri,
      customName: alarm.customSoundName,
    );

    return AlertDialog(
      title: const Text('Confirm Alarm Summary'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('Name', alarm.label),
            _row(
              'Time',
              TimeFormatter.formatFullTime(alarm.hour, alarm.minute, use24Hour: use24Hour),
            ),
            _row('Repeat', TimeFormatter.formatRepeatDays(alarm.repeatDays)),
            _row('Sound', '${sound.name} (${(alarm.volume * 100).round()}%)'),
            _row('Gradual Volume', alarm.gradualVolume ? 'Enabled' : 'Off'),
            _row(
              'Vibration',
              alarm.vibrate ? alarm.vibrationPattern.label : 'Off',
            ),
            const Divider(height: 20),
            Text(
              'Challenges',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            if (alarm.randomChallengeSelection)
              Text(
                'Random challenge selected at wake-up time',
                style: TextStyle(color: scheme.primary),
              )
            else
              ...alarm.challenges.asMap().entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${e.key + 1}. ${e.value.summaryLabel} (${e.value.difficulty.label})',
                        style: const TextStyle(color: RizeColors.textSecondary),
                      ),
                    ),
                  ),
            if (alarm.randomizeChallengeOrder && alarm.challenges.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '• Order randomized each morning',
                  style: TextStyle(color: scheme.primary, fontSize: 12),
                ),
              ),
            const Divider(height: 20),
            _row(
              'Snooze',
              alarm.snoozeEnabled
                  ? '${alarm.snoozeDurationMinutes} min (max ${alarm.maxSnoozeCount}x${alarm.challengeBeforeSnooze ? ', challenge required' : ''})'
                  : 'Off (Strict Mode)',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Back to Edit'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.check_rounded),
          label: const Text('Save & Schedule'),
        ),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                color: RizeColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

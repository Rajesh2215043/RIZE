import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/router.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/sound_catalog.dart';
import 'package:rize/core/errors/app_exception.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/core/utils/alarm_calculator.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/features/alarms/alarm_editor_screen.dart';
import 'package:rize/features/alarms/alarm_ringing_screen.dart';
import 'package:rize/shared/widgets/rize_button.dart';
import 'package:rize/shared/widgets/rize_card.dart';
import 'package:rize/shared/widgets/status_badge.dart';

class AlarmDetailsScreen extends ConsumerWidget {
  final String alarmId;

  const AlarmDetailsScreen({super.key, required this.alarmId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarms = ref.watch(alarmsProvider).value ?? [];
    final alarm = alarms.where((a) => a.id == alarmId).firstOrNull;
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;

    if (alarm == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Alarm Details')),
        body: const Center(child: Text('Alarm not found.')),
      );
    }

    final sound = SoundCatalog.findById(
      alarm.soundId,
      customUri: alarm.customSoundUri,
      customName: alarm.customSoundName,
    );
    final nextTrigger = AlarmCalculator.nextTriggerTime(alarm);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarm Details'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => AlarmEditorScreen(existingAlarm: alarm)),
              );
            },
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          RizeCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    StatusBadge(
                      label: alarm.isEnabled ? 'ACTIVE' : 'DISABLED',
                      color: alarm.isEnabled ? RizeColors.success : RizeColors.textSecondary,
                    ),
                    Text(
                      TimeFormatter.formatRepeatDays(alarm.repeatDays),
                      style: const TextStyle(color: RizeColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  TimeFormatter.formatFullTime(
                    alarm.hour,
                    alarm.minute,
                    use24Hour: settings.use24HourFormat,
                  ),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: 44,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const SizedBox(height: 4),
                Text(alarm.label, style: Theme.of(context).textTheme.titleLarge),
                if (nextTrigger != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Next ring in ${TimeFormatter.formatCountdown(nextTrigger.difference(DateTime.now()))}',
                    style: const TextStyle(color: RizeColors.success, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          RizeCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Challenges (${alarm.challenges.length})',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                if (alarm.randomChallengeSelection)
                  const Text('Random challenge will be chosen at trigger time.')
                else
                  ...alarm.challenges.asMap().entries.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 13,
                                backgroundColor: scheme.primary.withValues(alpha: 0.14),
                                foregroundColor: scheme.primary,
                                child: Text(
                                  '${e.key + 1}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(e.value.summaryLabel)),
                              StatusBadge(
                                label: e.value.difficulty.label,
                                color: RizeColors.warning,
                              ),
                            ],
                          ),
                        ),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RizeCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Audio, Vibration & Snooze', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                _detailRow('Sound', sound.name),
                _detailRow('Volume', '${(alarm.volume * 100).round()}%'),
                _detailRow('Gradual Ramp', alarm.gradualVolume ? 'On' : 'Off'),
                _detailRow(
                  'Vibration',
                  alarm.vibrate ? alarm.vibrationPattern.label : 'Off',
                ),
                _detailRow(
                  'Snooze',
                  alarm.snoozeEnabled
                      ? '${alarm.snoozeDurationMinutes}m (max ${alarm.maxSnoozeCount}x)'
                      : 'Off (Strict)',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          RizePrimaryButton(
            label: 'Test This Alarm Now',
            icon: Icons.play_circle_outline_rounded,
            onPressed: () async {
              try {
                await ref.read(alarmsProvider.notifier).triggerTestAlarm(alarm);
                if (context.mounted && !AlarmRingingScreen.isCurrentlyOpen) {
                  Navigator.of(context).pushNamed(AppRoutes.alarmRinging);
                }
              } on AppException catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.message), backgroundColor: RizeColors.error),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: RizeColors.textSecondary)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.end,
              maxLines: 2,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

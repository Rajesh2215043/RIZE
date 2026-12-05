import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/shared/widgets/rize_card.dart';

class BedtimeRoutineScreen extends ConsumerWidget {
  const BedtimeRoutineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final suggested = settings.suggestedBedtime;
    final hours = settings.targetSleepDurationMinutes ~/ 60;
    final mins = settings.targetSleepDurationMinutes % 60;
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Bedtime & Morning Routine')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          RizeCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SUGGESTED BEDTIME',
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  TimeFormatter.formatTimeOfDay(
                    suggested,
                    use24Hour: settings.use24HourFormat,
                  ),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 44),
                ),
                const SizedBox(height: 6),
                Text(
                  'Based on waking up at ${TimeFormatter.formatFullTime(settings.targetWakeHour, settings.targetWakeMinute, use24Hour: settings.use24HourFormat)} with ${hours}h ${mins > 0 ? '${mins}m ' : ''}rest.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          RizeCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.wb_sunny_outlined),
                  title: const Text('Preferred Wake-Up Time'),
                  trailing: Text(
                    TimeFormatter.formatFullTime(
                      settings.targetWakeHour,
                      settings.targetWakeMinute,
                      use24Hour: settings.use24HourFormat,
                    ),
                    style: TextStyle(color: accent, fontWeight: FontWeight.w700),
                  ),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: settings.targetWakeHour,
                        minute: settings.targetWakeMinute,
                      ),
                    );
                    if (picked != null) {
                      await notifier.updateSettings(
                        settings.copyWith(
                          targetWakeHour: picked.hour,
                          targetWakeMinute: picked.minute,
                        ),
                      );
                    }
                  },
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Target Rest Duration'),
                    Text(
                      '${hours}h ${mins}m',
                      style: TextStyle(color: accent, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                Slider(
                  value: settings.targetSleepDurationMinutes.toDouble(),
                  min: 300,
                  max: 600,
                  divisions: 10,
                  onChanged: (v) {
                    notifier.updateSettings(
                      settings.copyWith(targetSleepDurationMinutes: v.round()),
                    );
                  },
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bedtime Reminder'),
                  subtitle: Text(
                    'Notify at ${TimeFormatter.formatTimeOfDay(suggested, use24Hour: settings.use24HourFormat)} to wind down',
                  ),
                  value: settings.bedtimeReminderEnabled,
                  onChanged: (v) => notifier.updateSettings(
                    settings.copyWith(bedtimeReminderEnabled: v),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Morning Routine Check-In'),
                  subtitle: const Text('Gentle follow-up reminder 15 min after wake-up'),
                  value: settings.morningRoutineReminderEnabled,
                  onChanged: (v) => notifier.updateSettings(
                    settings.copyWith(morningRoutineReminderEnabled: v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Note: Routine calculations are personal scheduling aids and do not constitute medical or sleep-health advice.',
            style: TextStyle(color: RizeColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

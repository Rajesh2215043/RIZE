import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/shared/widgets/rize_logo.dart';

class EmptyAlarmsState extends StatelessWidget {
  final VoidCallback onCreateAlarm;
  final VoidCallback? onHowItWorks;

  const EmptyAlarmsState({
    super.key,
    required this.onCreateAlarm,
    this.onHowItWorks,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RizeLogo(size: 64),
          const SizedBox(height: 18),
          Text(
            'No alarms scheduled',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Set an alarm with a wake-up challenge—or tap a Quick Nap chip above—to prove you\'re awake before the ring stops.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: RizeColors.textSecondary,
              fontSize: 13.8,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: onCreateAlarm,
                icon: const Icon(Icons.add_alarm_rounded, size: 18),
                label: const Text('Create Alarm'),
              ),
              if (onHowItWorks != null)
                OutlinedButton.icon(
                  onPressed: onHowItWorks,
                  icon: Icon(
                    Icons.help_outline_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                  label: const Text('How RIZE works'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

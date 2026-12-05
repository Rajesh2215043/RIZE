import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/shared/widgets/rize_logo.dart';

class EmptyAlarmsState extends StatelessWidget {
  final VoidCallback onCreateAlarm;

  const EmptyAlarmsState({super.key, required this.onCreateAlarm});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 72),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RizeLogo(size: 64),
          const SizedBox(height: 18),
          Text(
            'No alarms yet',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap + below to schedule a challenge-locked alarm.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: RizeColors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';

Future<void> showHowRizeWorksSheet(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: scheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _HowRizeWorksSheetContent(),
  );
}

class _HowRizeWorksSheetContent extends StatelessWidget {
  const _HowRizeWorksSheetContent();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const steps = <_WorkflowStep>[
      _WorkflowStep(
        number: '1',
        title: 'Create an alarm & choose a mission',
        description:
            'Set your wake-up time, sound (or custom MP3), vibration pattern, and one or more challenges like Math, Typing, Shake, or QR Scan.',
        icon: Icons.alarm_add_rounded,
      ),
      _WorkflowStep(
        number: '2',
        title: 'Rings loudly even when locked',
        description:
            'RIZE wakes the screen over the lock screen, enforces your minimum alarm volume floor, and can route audio directly to the phone speaker.',
        icon: Icons.notifications_active_rounded,
      ),
      _WorkflowStep(
        number: '3',
        title: 'Solve the mission to silence it',
        description:
            'No accidental one-tap dismiss. If you try to press Back or Home while Wake-Up Guard is active, RIZE returns you straight to the mission.',
        icon: Icons.psychology_alt_rounded,
      ),
      _WorkflowStep(
        number: '4',
        title: 'Stay awake with routine & check-ins',
        description:
            'Check off your morning routine items, then tap "I\'m Awake!" on the post-wake check notification so the alarm does not re-trigger.',
        icon: Icons.verified_rounded,
      ),
    ];

    const quickTips = <_QuickTip>[
      _QuickTip(
        icon: Icons.bedtime_outlined,
        text: 'Use +15m to +1h Quick Nap chips for instant auto-deleting naps.',
      ),
      _QuickTip(
        icon: Icons.next_plan_outlined,
        text: 'Long-press any alarm card to skip only the next scheduled morning.',
      ),
      _QuickTip(
        icon: Icons.swipe_left_outlined,
        text: 'Swipe any alarm card left to delete it with an instant Undo bar.',
      ),
    ];

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        builder: (ctx, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            Icons.bolt_rounded,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'How RIZE Works',
                                style: Theme.of(ctx)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const Text(
                                "Don't just turn off your alarm. Prove you're awake.",
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: RizeColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    ...steps.map(
                      (step) => Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: scheme.outline.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                step.number,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          step.title,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        step.icon,
                                        size: 18,
                                        color: scheme.primary,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    step.description,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      height: 1.45,
                                      color: RizeColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Quick shortcuts',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: quickTips
                            .map(
                              (tip) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 5),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      tip.icon,
                                      size: 17,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        tip.text,
                                        style: const TextStyle(
                                          fontSize: 12.8,
                                          height: 1.4,
                                          color: RizeColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 50,
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Got it'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WorkflowStep {
  final String number;
  final String title;
  final String description;
  final IconData icon;

  const _WorkflowStep({
    required this.number,
    required this.title,
    required this.description,
    required this.icon,
  });
}

class _QuickTip {
  final IconData icon;
  final String text;

  const _QuickTip({required this.icon, required this.text});
}

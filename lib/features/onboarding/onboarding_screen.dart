import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/router.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/permissions/permission_models.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/shared/widgets/rize_button.dart';
import 'package:rize/shared/widgets/rize_card.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with WidgetsBindingObserver {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => ref.read(permissionProvider.notifier).refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(permissionProvider.notifier).refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    final current = ref.read(settingsProvider);
    await ref
        .read(settingsProvider.notifier)
        .updateSettings(current.copyWith(onboardingCompleted: true));
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.home);
  }

  void _nextPage() {
    if (_pageIndex < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissions = ref.watch(permissionProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(4, (i) {
                      final active = i == _pageIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.only(right: 6),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? scheme.primary
                              : RizeColors.borderSubtle,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                  TextButton(
                    onPressed: _finishOnboarding,
                    child: const Text(
                      'Skip',
                      style: TextStyle(color: RizeColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (idx) => setState(() => _pageIndex = idx),
                children: [
                  _OnboardingHowItWorksSlide(accentColor: scheme.primary),
                  _OnboardingSlide(
                    icon: Icons.extension_rounded,
                    accentColor: scheme.primary,
                    eyebrow: '02 / WAKE-UP MISSIONS',
                    title: 'Choose Your Challenge.',
                    description:
                        'Alarms only silence after you complete your mission. Chain multiple stages together and reorder them in any sequence.',
                    highlights: const [
                      'Math, Typing (with built-in lock keyboard) & Pattern puzzles',
                      'Sequence Memory, Sliding Grid & Physical Phone Shake',
                      'QR Code Scan — walk to the bathroom or kitchen to stop the ring',
                    ],
                  ),
                  const _OnboardingSlide(
                    icon: Icons.shield_rounded,
                    accentColor: RizeColors.success,
                    eyebrow: '03 / HEAVY-SLEEPER GUARD',
                    title: 'Built So You Stay Awake.',
                    description:
                        'RIZE keeps working after you silence the ring so half-asleep habits cannot pull you back into bed.',
                    highlights: [
                      'Wake-Up Guard blocks Back/Home escapes & enforces volume floor',
                      'Post-Wake Check sends an "Are you awake?" prompt minutes later',
                      '1-tap Quick Naps (+15m to +1h), morning checklists & JSON backups',
                    ],
                  ),
                  _OnboardingPermissionsSlide(
                    permissions: permissions,
                    onRequestNotifications: () => ref
                        .read(permissionProvider.notifier)
                        .requestNotifications(),
                    onOpenExactAlarm: () => ref
                        .read(permissionProvider.notifier)
                        .openSettings(RizePermissionType.exactAlarm),
                    onOpenFullScreenIntent: () => ref
                        .read(permissionProvider.notifier)
                        .openSettings(RizePermissionType.fullScreenIntent),
                    onOpenBattery: () => ref
                        .read(permissionProvider.notifier)
                        .openSettings(RizePermissionType.batteryOptimization),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: RizePrimaryButton(
                label: _pageIndex == 3 ? 'Enter RIZE' : 'Continue',
                icon: _pageIndex == 3
                    ? Icons.bolt_rounded
                    : Icons.arrow_forward_rounded,
                onPressed: _nextPage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingHowItWorksSlide extends StatelessWidget {
  final Color accentColor;

  const _OnboardingHowItWorksSlide({required this.accentColor});

  @override
  Widget build(BuildContext context) {
    const steps = <(String, String, String)>[
      (
        '1',
        'Pick a time & wake-up mission',
        'Choose your sound, repeat days, snooze rules, and challenge stages.',
      ),
      (
        '2',
        'RIZE rings over the lock screen',
        'Even if your phone is locked or muted lower than your volume floor, RIZE wakes the display and plays.',
      ),
      (
        '3',
        'Solve to silence & check in',
        'Complete your challenge, check off your morning routine, and confirm the post-wake check.',
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: accentColor.withValues(alpha: 0.35)),
            ),
            child: Icon(Icons.alarm_on_rounded, size: 36, color: accentColor),
          ),
          const SizedBox(height: 24),
          Text(
            '01 / HOW RIZE WORKS',
            style: TextStyle(
              color: accentColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Stop Snoozing.\nProve You\'re Awake.',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 30,
                  height: 1.18,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            'Unlike ordinary alarm clocks, RIZE has no effortless one-tap dismiss button. Here is what happens every morning:',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: RizeColors.textSecondary,
                  fontSize: 15.5,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 22),
          ...steps.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RizeCard(
                padding: const EdgeInsets.all(15),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        s.$1,
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.$2,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.$3,
                            style: const TextStyle(
                              color: RizeColors.textSecondary,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String eyebrow;
  final String title;
  final String description;
  final List<String> highlights;

  const _OnboardingSlide({
    required this.icon,
    required this.accentColor,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.highlights,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: accentColor.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, size: 36, color: accentColor),
          ),
          const SizedBox(height: 24),
          Text(
            eyebrow,
            style: TextStyle(
              color: accentColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: RizeColors.textSecondary,
                  fontSize: 15.5,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 24),
          ...highlights.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RizeCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: 14.2,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPermissionsSlide extends StatelessWidget {
  final RizePermissionSnapshot permissions;
  final VoidCallback onRequestNotifications;
  final VoidCallback onOpenExactAlarm;
  final VoidCallback onOpenFullScreenIntent;
  final VoidCallback onOpenBattery;

  const _OnboardingPermissionsSlide({
    required this.permissions,
    required this.onRequestNotifications,
    required this.onOpenExactAlarm,
    required this.onOpenFullScreenIntent,
    required this.onOpenBattery,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Icon(Icons.verified_user_rounded, size: 36, color: accent),
          ),
          const SizedBox(height: 24),
          Text(
            '04 / RELIABLE DELIVERY',
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Grant Core Alarm Access.',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            'RIZE runs 100% offline. Each permission below explains why Android needs it so your morning alarm never misses a beat.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontSize: 14.5, height: 1.45),
          ),
          const SizedBox(height: 18),
          _PermissionPromptCard(
            title: 'Notifications',
            description:
                'Why: Runs the active alarm sound service and delivers post-wake "Are you awake?" check-ins.',
            isGranted: permissions.notifications.isSatisfied,
            buttonLabel: 'Allow',
            onAction: onRequestNotifications,
          ),
          const SizedBox(height: 10),
          _PermissionPromptCard(
            title: 'Exact Alarm Scheduling',
            description:
                'Why: Fires alarms at the exact scheduled minute instead of delaying during battery Doze.',
            isGranted: permissions.exactAlarm.isSatisfied,
            buttonLabel: 'Enable',
            onAction: onOpenExactAlarm,
          ),
          const SizedBox(height: 10),
          _PermissionPromptCard(
            title: 'Full-Screen Alarm Access',
            description:
                'Why: Opens the ringing challenge directly over your lock screen when the alarm triggers.',
            isGranted: permissions.fullScreenIntent.isSatisfied,
            buttonLabel: 'Allow',
            onAction: onOpenFullScreenIntent,
          ),
          const SizedBox(height: 10),
          _PermissionPromptCard(
            title: 'Unrestricted Battery',
            description:
                'Why: Prevents Android from killing background alarm services overnight.',
            isGranted: permissions.batteryOptimization.isSatisfied,
            buttonLabel: 'Set',
            onAction: onOpenBattery,
          ),
        ],
      ),
    );
  }
}

class _PermissionPromptCard extends StatelessWidget {
  final String title;
  final String description;
  final bool isGranted;
  final String buttonLabel;
  final VoidCallback onAction;

  const _PermissionPromptCard({
    required this.title,
    required this.description,
    required this.isGranted,
    required this.buttonLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return RizeCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isGranted
                ? Icons.verified_rounded
                : Icons.notifications_active_outlined,
            color: isGranted ? RizeColors.success : RizeColors.warning,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 12.6, height: 1.38),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          isGranted
              ? const Chip(
                  label: Text(
                    'Ready',
                    style: TextStyle(color: RizeColors.success, fontSize: 12),
                  ),
                  side: BorderSide(color: RizeColors.success),
                )
              : FilledButton.tonal(
                  onPressed: onAction,
                  child: Text(buttonLabel),
                ),
        ],
      ),
    );
  }
}

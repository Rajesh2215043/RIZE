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

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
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
                              ? Theme.of(context).colorScheme.primary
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
                  _OnboardingSlide(
                    icon: Icons.snooze_rounded,
                    accentColor: RizeColors.error,
                    eyebrow: '01 / BREAK THE CYCLE',
                    title: 'Stop Snoozing.',
                    description:
                        'RIZE is built for heavy sleepers who tap dismiss half-asleep and wake up an hour late. Break the habit of automatic dismissal for good.',
                    highlights: const [
                      'No effortless one-tap dismiss button',
                      'Optional strict no-snooze mode',
                      'Designed to wake both body and mind',
                    ],
                  ),
                  _OnboardingSlide(
                    icon: Icons.psychology_rounded,
                    accentColor: Theme.of(context).colorScheme.primary,
                    eyebrow: '02 / ACTIVE VERIFICATION',
                    title: "Prove You're Awake.",
                    description:
                        'Every alarm requires completing your chosen mental or physical challenge before audio and vibration will stop.',
                    highlights: const [
                      'Sequential multi-challenge missions',
                      'Progress persists even if interrupted',
                      'Authentic native Android alarm engine',
                    ],
                  ),
                  _OnboardingSlide(
                    icon: Icons.extension_rounded,
                    accentColor: RizeColors.warning,
                    eyebrow: '03 / MODULAR MISSIONS',
                    title: 'Choose Your Challenge.',
                    description:
                        'Mix and match Math equations, Typing passages, Memory sequences, Pattern puzzles, Sliding grids, Shake targets, or Bathroom QR scans.',
                    highlights: const [
                      'Math, Typing & Sequence Memory',
                      'Pattern Recognition & Sliding Tile Puzzles',
                      'Physical Shake & Location QR Code Scan',
                    ],
                  ),
                  _OnboardingPermissionsSlide(
                    permissions: permissions,
                    onRequestNotifications: () =>
                        ref.read(permissionProvider.notifier).requestNotifications(),
                    onOpenExactAlarm: () => ref
                        .read(permissionProvider.notifier)
                        .openSettings(RizePermissionType.exactAlarm),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: RizePrimaryButton(
                label: _pageIndex == 3 ? 'Enter RIZE' : 'Continue',
                icon: _pageIndex == 3 ? Icons.bolt_rounded : Icons.arrow_forward_rounded,
                onPressed: _nextPage,
              ),
            ),
          ],
        ),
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
          const SizedBox(height: 16),
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: accentColor.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, size: 38, color: accentColor),
          ),
          const SizedBox(height: 28),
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
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 14),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: RizeColors.textSecondary,
                  fontSize: 16,
                  height: 1.55,
                ),
          ),
          const SizedBox(height: 28),
          ...highlights.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RizeCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: accentColor, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w500,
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

  const _OnboardingPermissionsSlide({
    required this.permissions,
    required this.onRequestNotifications,
    required this.onOpenExactAlarm,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: RizeColors.success.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: RizeColors.success.withValues(alpha: 0.35)),
            ),
            child: const Icon(Icons.trending_up_rounded, size: 38, color: RizeColors.success),
          ),
          const SizedBox(height: 28),
          Text(
            '04 / MORNING CONSISTENCY',
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Take Control of Your Mornings.',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            'Track wake-up streaks, completion speed, and alarm history. To fire alarms reliably on Android, allow Notifications and Exact Alarms below (optional permissions can be configured later in Settings).',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 20),
          _PermissionPromptCard(
            title: 'Notifications',
            description:
                'Required so RIZE can display active alarm alerts and play sound via a foreground service.',
            isGranted: permissions.notifications.isSatisfied,
            buttonLabel: 'Allow',
            onAction: onRequestNotifications,
          ),
          const SizedBox(height: 12),
          _PermissionPromptCard(
            title: 'Exact Alarm Scheduling',
            description:
                'Lets Android wake the device at the exact scheduled minute instead of delaying alarms.',
            isGranted: permissions.exactAlarm.isSatisfied,
            buttonLabel: 'Configure',
            onAction: onOpenExactAlarm,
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
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isGranted ? Icons.verified_rounded : Icons.notifications_active_outlined,
            color: isGranted ? RizeColors.success : RizeColors.warning,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(description, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: 8),
          isGranted
              ? const Chip(
                  label: Text('Ready', style: TextStyle(color: RizeColors.success, fontSize: 12)),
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/router.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/app_constants.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/shared/widgets/rize_logo.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _riseAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _riseAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _fadeAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
    );
    _controller.forward();
    _navigateNext();
  }

  Future<void> _navigateNext() async {
    await Future.delayed(const Duration(milliseconds: 1050));
    if (!mounted) return;

    final session = await ref.read(activeSessionProvider.notifier).refresh();
    if (!mounted) return;

    if (session != null && !session.isCompleted && !session.isSnoozed) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.alarmRinging);
      return;
    }

    // Wait briefly for SharedPreferences settings load if still at defaults
    await Future.delayed(const Duration(milliseconds: 80));
    if (!mounted) return;

    final settings = ref.read(settingsProvider);
    Navigator.of(context).pushReplacementNamed(
      settings.onboardingCompleted ? AppRoutes.home : AppRoutes.onboarding,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RizeColors.bgPrimary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _riseAnim,
              builder: (context, _) {
                return RizeLogo(
                  size: 108,
                  showWordmark: true,
                  animationProgress: _riseAnim.value,
                );
              },
            ),
            const SizedBox(height: 16),
            FadeTransition(
              opacity: _fadeAnim,
              child: const Text(
                AppConstants.tagline,
                style: TextStyle(
                  color: RizeColors.textSecondary,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

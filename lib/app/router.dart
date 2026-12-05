import 'package:flutter/material.dart';
import 'package:rize/features/alarms/alarm_ringing_screen.dart';
import 'package:rize/features/dashboard/main_shell_screen.dart';
import 'package:rize/features/onboarding/onboarding_screen.dart';
import 'package:rize/features/onboarding/splash_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String alarmRinging = '/alarm-ringing';
}

class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return switch (settings.name) {
      AppRoutes.splash => MaterialPageRoute(builder: (_) => const SplashScreen()),
      AppRoutes.onboarding => MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      AppRoutes.home => MaterialPageRoute(builder: (_) => const MainShellScreen()),
      AppRoutes.alarmRinging => MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const AlarmRingingScreen(),
        ),
      _ => MaterialPageRoute(builder: (_) => const SplashScreen()),
    };
  }
}

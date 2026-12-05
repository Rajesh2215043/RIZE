import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/router.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/app_constants.dart';
import 'package:rize/data/repositories/settings_repository.dart';

class RizeApp extends ConsumerWidget {
  final String initialRoute;

  const RizeApp({super.key, this.initialRoute = AppRoutes.splash});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      themeMode: settings.themePreference.themeMode,
      theme: RizeTheme.light(accent: settings.accentColor),
      darkTheme: RizeTheme.dark(accent: settings.accentColor),
      initialRoute: initialRoute,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}

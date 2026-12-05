import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/app.dart';
import 'package:rize/app/router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final platformRoute =
      WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  final initialRoute = platformRoute == AppRoutes.alarmRinging
      ? AppRoutes.alarmRinging
      : AppRoutes.splash;

  runApp(
    ProviderScope(
      child: RizeApp(initialRoute: initialRoute),
    ),
  );
}

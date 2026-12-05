import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/router.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/features/alarms/alarm_ringing_screen.dart';
import 'package:rize/features/dashboard/dashboard_screen.dart';
import 'package:rize/features/history/history_screen.dart';
import 'package:rize/features/settings/settings_screen.dart';
import 'package:rize/features/statistics/statistics_screen.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen>
    with WidgetsBindingObserver {
  int _tabIndex = 0;
  StreamSubscription<Map<String, dynamic>>? _eventSub;
  bool _openingRinging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenNativeEvents();
    Future.microtask(_checkActiveSessionAndPermissions);
  }

  void _listenNativeEvents() {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    _eventSub = bridge.alarmEvents.listen((event) {
      final type = event['type'] as String?;
      if (type == 'alarmTriggered') {
        _openRingingIfNeeded();
      } else if (type == 'alarmsChanged') {
        ref.read(alarmsProvider.notifier).refresh();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkActiveSessionAndPermissions();
    }
  }

  Future<void> _checkActiveSessionAndPermissions() async {
    await ref.read(permissionProvider.notifier).refresh();
    await ref.read(alarmsProvider.notifier).refresh();
    await _openRingingIfNeeded();
  }

  Future<void> _openRingingIfNeeded() async {
    if (_openingRinging || AlarmRingingScreen.isCurrentlyOpen || !mounted) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _openingRinging = true;
    try {
      final bridge = ref.read(nativeAlarmBridgeProvider);
      if (await bridge.isAlarmActivityActive()) {
        return;
      }
      final session = await ref.read(activeSessionProvider.notifier).refresh();
      if (!mounted || AlarmRingingScreen.isCurrentlyOpen) return;
      if (session != null && !session.isCompleted && !session.isSnoozed) {
        if (await bridge.isAlarmActivityActive()) {
          return;
        }
        if (!mounted) return;
        await Navigator.of(context).pushNamed(AppRoutes.alarmRinging);
        if (mounted) {
          ref.read(alarmsProvider.notifier).refresh();
        }
      }
    } finally {
      _openingRinging = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _eventSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(onSwitchTab: (idx) => setState(() => _tabIndex = idx)),
      const HistoryScreen(),
      const StatisticsScreen(),
      const SettingsScreen(),
    ];

    final theme = Theme.of(context);
    return Scaffold(
      body: Stack(
        children: List.generate(screens.length, (i) {
          final active = i == _tabIndex;
          return IgnorePointer(
            ignoring: !active,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              opacity: active ? 1.0 : 0.0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                offset: active ? Offset.zero : const Offset(0, 0.015),
                child: screens[i],
              ),
            ),
          );
        }),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.45),
              width: 0.8,
            ),
          ),
        ),
        child: NavigationBar(
          height: 66,
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications_rounded),
              label: 'Alarms',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights_rounded),
              label: 'Stats',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

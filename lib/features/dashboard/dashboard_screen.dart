import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/router.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/errors/app_exception.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/core/utils/alarm_calculator.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/features/alarms/alarm_editor_screen.dart';
import 'package:rize/features/alarms/alarm_ringing_screen.dart';
import 'package:rize/features/challenges/challenge_selection_screen.dart';
import 'package:rize/features/dashboard/widgets/alarm_card.dart';
import 'package:rize/features/dashboard/widgets/empty_alarms_state.dart';
import 'package:rize/features/permissions/permissions_screen.dart';
import 'package:rize/features/sounds/sound_library_screen.dart';
import 'package:rize/shared/widgets/how_rize_works_sheet.dart';
import 'package:rize/shared/widgets/rize_logo.dart';
import 'package:uuid/uuid.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final ValueChanged<int> onSwitchTab;

  const DashboardScreen({super.key, required this.onSwitchTab});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  static const _uuid = Uuid();
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alarmsAsync = ref.watch(alarmsProvider);
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Row(
          children: [
            RizeLogo(size: 22),
            SizedBox(width: 9),
            Text(
              'RIZE',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.8,
                fontSize: 20,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'More options',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              switch (value) {
                case 'test':
                  _runTestAlarm(context, ref);
                case 'how':
                  showHowRizeWorksSheet(context);
                case 'challenges':
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ChallengeSelectionScreen(),
                    ),
                  );
                case 'sounds':
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SoundLibraryScreen(),
                    ),
                  );
              }
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem(
                value: 'test',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.play_arrow_rounded),
                  title: Text('Test alarm'),
                ),
              ),
              PopupMenuItem(
                value: 'how',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.help_outline_rounded),
                  title: Text('How RIZE works'),
                ),
              ),
              PopupMenuItem(
                value: 'challenges',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.extension_outlined),
                  title: Text('Challenge lab'),
                ),
              ),
              PopupMenuItem(
                value: 'sounds',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.music_note_outlined),
                  title: Text('Sound library'),
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: SizedBox(
        width: 58,
        height: 58,
        child: FloatingActionButton(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          onPressed: () => _openCreateAlarm(context),
          child: const Icon(Icons.add_rounded, size: 28),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(permissionProvider.notifier).refresh();
          await ref.read(alarmsProvider.notifier).refresh();
        },
        child: alarmsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Could not load alarms: $err'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.read(alarmsProvider.notifier).refresh(),
                child: const Text('Retry'),
              ),
            ],
          ),
          data: (alarms) {
            final next = AlarmCalculator.findSoonestAlarm(alarms, now: _now);
            final headline = next == null
                ? 'No upcoming alarms'
                : 'Alarm in ${TimeFormatter.formatVerboseCountdown(next.remainingFrom(_now))}';
            final perms = ref.watch(permissionProvider);

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
              children: [
                Text(
                  headline,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.3,
                    color: next == null
                        ? RizeColors.textSecondary
                        : scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 14),
                _QuickNapBar(
                  onSelectMinutes: (mins) =>
                      _createQuickNap(context, ref, mins),
                ),
                if (!perms.isCoreAlarmReady) ...[
                  const SizedBox(height: 14),
                  _PermissionAttentionBanner(
                    onFix: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PermissionsScreen(),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (alarms.isEmpty)
                  EmptyAlarmsState(
                    onCreateAlarm: () => _openCreateAlarm(context),
                    onHowItWorks: () => showHowRizeWorksSheet(context),
                  )
                else
                  ...alarms.map(
                    (alarm) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Dismissible(
                        key: ValueKey('alarm_dismiss_${alarm.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 22),
                          decoration: BoxDecoration(
                            color: RizeColors.error.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Delete',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                        onDismissed: (_) =>
                            _swipeDeleteWithUndo(context, ref, alarm),
                        child: AlarmCard(
                          alarm: alarm,
                          use24Hour: settings.use24HourFormat,
                          onTap: () => _openEditAlarm(context, alarm),
                          onToggle: (val) =>
                              _toggleAlarm(context, ref, alarm, val),
                          onQuickUpdate: (updated) =>
                              _saveUpdatedAlarm(context, ref, updated),
                          onEdit: () => _openEditAlarm(context, alarm),
                          onDelete: () => _confirmDelete(context, ref, alarm),
                          onTest: () => _runTestAlarm(
                            context,
                            ref,
                            alarmOverride: alarm,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _createQuickNap(
    BuildContext context,
    WidgetRef ref,
    int minutes,
  ) async {
    await ref.read(permissionProvider.notifier).refresh();
    final settings = ref.read(settingsProvider);
    final now = DateTime.now();
    final target = now.add(Duration(minutes: minutes));
    final label = minutes >= 60
        ? 'Power Nap (${minutes ~/ 60}h)'
        : 'Power Nap (${minutes}m)';

    final nap = AlarmModel(
      id: _uuid.v4(),
      nativeId: AlarmsNotifier.generateNativeId(),
      label: label,
      hour: target.hour,
      minute: target.minute,
      repeatDays: const [],
      oneTimeDateMillis: target.millisecondsSinceEpoch,
      isEnabled: true,
      isQuickNap: true,
      soundId: settings.defaultSoundId,
      volume: settings.defaultVolume,
      vibrate: settings.defaultVibrate,
      vibrationPattern: settings.defaultVibrationPattern,
      gradualVolume: false,
      snoozeEnabled: false,
      challenges: [
        ChallengeConfig.defaultsFor(
          settings.defaultChallengeType,
          difficulty: settings.defaultDifficulty,
          accuracyThreshold: settings.defaultTypingAccuracy,
        ),
      ],
      createdAtMillis: now.millisecondsSinceEpoch,
      updatedAtMillis: now.millisecondsSinceEpoch,
    );

    try {
      await ref.read(alarmsProvider.notifier).saveAlarm(nap);
      if (context.mounted) {
        final formatted = TimeFormatter.formatFullTime(
          target.hour,
          target.minute,
          use24Hour: settings.use24HourFormat,
        );
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('$label set for $formatted')),
          );
      }
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: RizeColors.error),
        );
      }
    }
  }

  Future<void> _swipeDeleteWithUndo(
    BuildContext context,
    WidgetRef ref,
    AlarmModel alarm,
  ) async {
    await ref.read(alarmsProvider.notifier).deleteAlarm(alarm);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${alarm.label}"'),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () {
              ref.read(alarmsProvider.notifier).saveAlarm(alarm);
            },
          ),
        ),
      );
  }

  void _openCreateAlarm(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AlarmEditorScreen()),
    );
  }

  void _openEditAlarm(BuildContext context, AlarmModel alarm) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AlarmEditorScreen(existingAlarm: alarm),
      ),
    );
  }

  Future<void> _toggleAlarm(
    BuildContext context,
    WidgetRef ref,
    AlarmModel alarm,
    bool val,
  ) async {
    try {
      await ref.read(alarmsProvider.notifier).toggleAlarm(alarm, val);
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: RizeColors.error),
        );
      }
    }
  }

  Future<void> _saveUpdatedAlarm(
    BuildContext context,
    WidgetRef ref,
    AlarmModel updated,
  ) async {
    try {
      await ref.read(alarmsProvider.notifier).saveAlarm(updated);
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: RizeColors.error),
        );
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AlarmModel alarm,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Alarm?'),
        content: Text('Delete "${alarm.label}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: RizeColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(alarmsProvider.notifier).deleteAlarm(alarm);
    }
  }

  Future<void> _runTestAlarm(
    BuildContext context,
    WidgetRef ref, {
    AlarmModel? alarmOverride,
  }) async {
    await ref.read(permissionProvider.notifier).refresh();
    final alarms = ref.read(alarmsProvider).value ?? [];
    final settings = ref.read(settingsProvider);
    final now = DateTime.now();

    final sample = alarmOverride ??
        (alarms.isNotEmpty
            ? alarms.first
            : AlarmModel(
                id: _uuid.v4(),
                nativeId: AlarmsNotifier.generateNativeId(),
                label: 'RIZE Test Alarm',
                hour: now.hour,
                minute: now.minute,
                soundId: settings.defaultSoundId,
                volume: settings.defaultVolume,
                vibrate: settings.defaultVibrate,
                vibrationPattern: settings.defaultVibrationPattern,
                snoozeEnabled: settings.defaultSnoozeEnabled,
                snoozeDurationMinutes: settings.defaultSnoozeDurationMinutes,
                challenges: [
                  ChallengeConfig.defaultsFor(
                    settings.defaultChallengeType,
                    difficulty: settings.defaultDifficulty,
                    accuracyThreshold: settings.defaultTypingAccuracy,
                  ),
                ],
                gradualVolume: false,
                createdAtMillis: now.millisecondsSinceEpoch,
                updatedAtMillis: now.millisecondsSinceEpoch,
              ));

    try {
      await ref.read(alarmsProvider.notifier).triggerTestAlarm(sample);
      if (context.mounted && !AlarmRingingScreen.isCurrentlyOpen) {
        Navigator.of(context).pushNamed(AppRoutes.alarmRinging);
      }
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: RizeColors.error),
        );
      }
    }
  }
}

class _QuickNapBar extends StatelessWidget {
  final ValueChanged<int> onSelectMinutes;

  const _QuickNapBar({required this.onSelectMinutes});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const presets = <(int, String)>[
      (15, '+15m'),
      (30, '+30m'),
      (45, '+45m'),
      (60, '+1h'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.bedtime_outlined,
                  size: 15,
                  color: scheme.primary,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Quick Nap',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: RizeColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ...presets.map(
            (p) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                backgroundColor: scheme.surfaceContainerHighest,
                side: BorderSide(color: scheme.outline.withValues(alpha: 0.7)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(99),
                ),
                label: Text(
                  p.$2,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                onPressed: () => onSelectMinutes(p.$1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionAttentionBanner extends StatelessWidget {
  final VoidCallback onFix;

  const _PermissionAttentionBanner({required this.onFix});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: RizeColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: RizeColors.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: RizeColors.warning,
            size: 20,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Core alarm permissions needed so alarms ring on time.',
              style: TextStyle(
                fontSize: 12.6,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onFix,
            child: const Text('Fix'),
          ),
        ],
      ),
    );
  }
}


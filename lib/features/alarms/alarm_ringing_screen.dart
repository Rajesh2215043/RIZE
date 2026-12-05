import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:rize/app/router.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/core/services/native_alarm_bridge.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/active_session_model.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/models/user_settings_model.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/features/challenges/challenge_engine.dart';
import 'package:rize/features/challenges/shake/shake_challenge_widget.dart';
import 'package:rize/shared/animations/pulse_ring.dart';
import 'package:rize/shared/widgets/rize_button.dart';
import 'package:rize/shared/widgets/rize_logo.dart';

enum _RingingStage {
  intro,
  solvingChallenge,
  snoozeChallenge,
  emergencyShake,
  victory,
}

class AlarmRingingScreen extends ConsumerStatefulWidget {
  static bool isCurrentlyOpen = false;

  const AlarmRingingScreen({super.key});

  @override
  ConsumerState<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends ConsumerState<AlarmRingingScreen> {
  _RingingStage _stage = _RingingStage.intro;
  late Timer _clockTimer;
  Timer? _emergencyHoldTimer;
  double _holdProgress = 0.0;
  DateTime _now = DateTime.now();
  late final NativeAlarmBridge _bridge;

  int _idleSecondsLeft = 60;
  bool _audioResumedByTimeout = false;

  // Victory screen snapshot so quick-nap deletion doesn't wipe memo/checklist
  String? _completedHistoryId;
  String? _victoryMemo;
  List<String> _victoryChecklist = const [];
  final Set<int> _checkedRoutineIndices = {};

  @override
  void initState() {
    super.initState();
    AlarmRingingScreen.isCurrentlyOpen = true;
    _bridge = ref.read(nativeAlarmBridgeProvider);
    final settings = ref.read(settingsProvider);
    _idleSecondsLeft = settings.challengeTimeLimitSeconds;

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final curSettings = ref.read(settingsProvider);
      setState(() {
        _now = DateTime.now();
        if (_stage == _RingingStage.solvingChallenge) {
          if (_idleSecondsLeft > 0) {
            _idleSecondsLeft--;
          }
          if (_idleSecondsLeft == 0 && !_audioResumedByTimeout) {
            _audioResumedByTimeout = true;
            _bridge.setChallengeAudioPaused(false);
          }
        } else if (!curSettings.playAlarmDuringChallenges &&
            _stage == _RingingStage.intro &&
            _audioResumedByTimeout) {
          _audioResumedByTimeout = false;
        }
      });
    });

    Future.microtask(() async {
      final session = await ref.read(activeSessionProvider.notifier).refresh();
      if (!mounted) return;
      if (session != null && !session.isCompleted && !session.isSnoozed) {
        await _bridge.setRingBackLock(true);
        if (session.currentChallengeIndex > 0 ||
            session.currentChallengeProgress.isNotEmpty) {
          _enterSolvingStage(ref.read(settingsProvider));
        }
      }
    });
  }

  @override
  void dispose() {
    AlarmRingingScreen.isCurrentlyOpen = false;
    _clockTimer.cancel();
    _emergencyHoldTimer?.cancel();
    _bridge.setChallengeAudioPaused(false);
    _bridge.setRingBackLock(false);
    super.dispose();
  }

  AlarmModel? _findAlarm(ActiveSessionModel session) {
    final alarms = ref.read(alarmsProvider).value ?? [];
    return alarms.where((a) => a.id == session.alarmId).firstOrNull;
  }

  void _enterSolvingStage(UserSettingsModel settings) {
    setState(() {
      _stage = _RingingStage.solvingChallenge;
      _idleSecondsLeft = settings.challengeTimeLimitSeconds;
      _audioResumedByTimeout = false;
    });
    if (!settings.playAlarmDuringChallenges) {
      _bridge.setChallengeAudioPaused(true);
    }
  }

  void _onChallengeActivity(UserSettingsModel settings) {
    if (_stage != _RingingStage.solvingChallenge) return;
    final needsResumePause = _audioResumedByTimeout;
    setState(() {
      _idleSecondsLeft = settings.challengeTimeLimitSeconds;
      _audioResumedByTimeout = false;
    });
    if (needsResumePause && !settings.playAlarmDuringChallenges) {
      _bridge.setChallengeAudioPaused(true);
    }
  }

  Future<void> _onChallengeCompleted(
    ActiveSessionModel session,
    Map<String, dynamic> meta,
  ) async {
    final settings = ref.read(settingsProvider);
    if (settings.useChallengeSoundEffects) {
      await _bridge.playChallengeSoundEffect(correct: true);
    }

    final notifier = ref.read(activeSessionProvider.notifier);
    await notifier.advanceChallenge(meta);
    final updated = ref.read(activeSessionProvider);
    if (updated == null || updated.isCompleted) {
      final alarm = _findAlarm(session);
      final showPost = alarm?.showMemoAfterAlarm ?? false;
      final memoText = showPost && (alarm?.memo?.trim().isNotEmpty ?? false)
          ? alarm!.memo!.trim()
          : null;
      final checklist =
          showPost ? [...(alarm?.routineChecklist ?? const <String>[])] : const <String>[];

      await _bridge.setChallengeAudioPaused(false);
      await _bridge.setRingBackLock(false);
      if (mounted) {
        setState(() {
          _victoryMemo = memoText;
          _victoryChecklist = checklist;
          _checkedRoutineIndices.clear();
          _stage = _RingingStage.victory;
        });
      }
      final historyId = await notifier.completeAlarm();
      if (mounted) {
        setState(() => _completedHistoryId = historyId);
      }
    } else {
      _onChallengeActivity(settings);
    }
  }

  Future<void> _handleSnoozeRequest(
    ActiveSessionModel session,
    AlarmModel? alarm,
  ) async {
    final snoozeEnabled = alarm?.snoozeEnabled ?? true;
    final maxSnoozes = alarm?.maxSnoozeCount ?? 2;
    final snoozeDuration = alarm?.snoozeDurationMinutes ?? 5;
    final challengeBeforeSnooze = alarm?.challengeBeforeSnooze ?? false;

    if (!snoozeEnabled) return;
    if (session.snoozeCount >= maxSnoozes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum snooze limit reached. Solve the challenge to dismiss.'),
          backgroundColor: RizeColors.error,
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Snooze Alarm?'),
        content: Text(
          'Snooze for $snoozeDuration minutes? '
          '(${maxSnoozes - session.snoozeCount} remaining)',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Snooze $snoozeDuration min'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    if (challengeBeforeSnooze) {
      setState(() => _stage = _RingingStage.snoozeChallenge);
    } else {
      await _bridge.setChallengeAudioPaused(false);
      await _bridge.setRingBackLock(false);
      await ref.read(activeSessionProvider.notifier).snoozeAlarm(snoozeDuration);
      if (mounted) _exitRinging();
    }
  }

  void _startEmergencyHold(ActiveSessionModel session, int holdSeconds) {
    _emergencyHoldTimer?.cancel();
    setState(() => _holdProgress = 0.02);
    final totalMs = holdSeconds * 1000;
    const stepMs = 50;
    var elapsed = 0;
    _emergencyHoldTimer = Timer.periodic(const Duration(milliseconds: stepMs), (timer) {
      elapsed += stepMs;
      if (!mounted) {
        timer.cancel();
        return;
      }
      final progress = (elapsed / totalMs).clamp(0.0, 1.0);
      setState(() => _holdProgress = progress);
      if (progress >= 1.0) {
        timer.cancel();
        setState(() => _holdProgress = 0.0);
        _confirmEmergencyStop(session);
      }
    });
  }

  void _cancelEmergencyHold() {
    _emergencyHoldTimer?.cancel();
    if (mounted && _holdProgress > 0) {
      setState(() => _holdProgress = 0.0);
    }
  }

  Future<void> _confirmEmergencyStop(ActiveSessionModel session) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Emergency Stop'),
        content: const Text(
          'This silences the alarm without completing your challenge and records an Emergency Stop in history.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep Solving')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: RizeColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Stop Alarm'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    await _executeEmergencyStop();
  }

  Future<void> _executeEmergencyStop() async {
    await _bridge.setChallengeAudioPaused(false);
    await _bridge.setRingBackLock(false);
    await ref.read(activeSessionProvider.notifier).emergencyStop();
    if (mounted) _exitRinging();
  }

  Future<void> _toggleRoutineItem(int index) async {
    HapticFeedback.selectionClick();
    setState(() {
      if (_checkedRoutineIndices.contains(index)) {
        _checkedRoutineIndices.remove(index);
      } else {
        _checkedRoutineIndices.add(index);
      }
    });
    final histId = _completedHistoryId;
    if (histId != null && _victoryChecklist.isNotEmpty) {
      await ref.read(historyProvider.notifier).updateRoutineCompletion(
            histId,
            completedCount: _checkedRoutineIndices.length,
            totalCount: _victoryChecklist.length,
          );
    }
  }

  Future<void> _exitRinging() async {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    final closedNative = await _bridge.exitAlarmScreen();
    if (!closedNative && mounted) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(activeSessionProvider);
    final settings = ref.watch(settingsProvider);

    if (session == null && _stage != _RingingStage.victory) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const RizeLogo(size: 72),
              const SizedBox(height: 16),
              const Text(
                'No active alarm session.',
                style: TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _exitRinging,
                child: const Text('Return Home'),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: _stage == _RingingStage.victory,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _stage != _RingingStage.victory && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Solve the wake-up challenge to unlock and exit.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: KeyedSubtree(
              key: ValueKey(_stage),
              child: switch (_stage) {
                _RingingStage.intro => _buildIntro(session!, settings),
                _RingingStage.solvingChallenge =>
                  _buildChallengeStage(session!, settings),
                _RingingStage.snoozeChallenge =>
                  _buildSnoozeChallengeStage(session!),
                _RingingStage.emergencyShake =>
                  _buildEmergencyShakeStage(session!),
                _RingingStage.victory => _buildVictory(settings),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntro(ActiveSessionModel session, UserSettingsModel settings) {
    final alarm = _findAlarm(session);
    final scheme = Theme.of(context).colorScheme;
    final snoozeAllowed = (alarm?.snoozeEnabled ?? true) &&
        session.snoozeCount < (alarm?.maxSnoozeCount ?? 2);
    final timePart = TimeFormatter.formatTimeParts(
      _now.hour,
      _now.minute,
      use24Hour: settings.use24HourFormat,
    );
    final period = TimeFormatter.formatPeriodLower(_now.hour);

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _OledPill(
                icon: Icons.notifications_active_rounded,
                label: session.isTestSession ? 'TEST ALARM' : 'ALARM RINGING',
                color: RizeColors.error,
              ),
              const _OledPill(
                icon: Icons.lock_outline_rounded,
                label: 'CHALLENGE LOCKED',
                color: RizeColors.textSecondary,
              ),
            ],
          ),
          const Spacer(),
          PulseRing(
            color: scheme.primary,
            size: 146,
            child: const RizeLogo(size: 74),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                timePart,
                style: const TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -2.2,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              if (!settings.use24HourFormat) ...[
                const SizedBox(width: 8),
                Text(
                  period,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ],
            ],
          ),
          Text(
            DateFormat('EEEE, MMM d').format(_now),
            style: const TextStyle(
              color: RizeColors.textSecondary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            session.alarmLabel,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF16161A),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF26262E)),
            ),
            child: Column(
              children: [
                Text(
                  'Mission: ${session.challenges.map((c) => c.type.title).join(' → ')}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  settings.playAlarmDuringChallenges
                      ? 'Audio stays active while you solve'
                      : 'Audio pauses briefly while you solve (${settings.challengeTimeLimitSeconds}s timeout)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: RizeColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          RizePrimaryButton(
            label: 'WAKE UP & SOLVE',
            icon: Icons.bolt_rounded,
            height: 58,
            onPressed: () => _enterSolvingStage(settings),
          ),
          if (snoozeAllowed) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF2C2C36)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => _handleSnoozeRequest(session, alarm),
                icon: const Icon(Icons.snooze_rounded, size: 19),
                label: Text('Snooze (${alarm?.snoozeDurationMinutes ?? 5} min)'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _buildEmergencyFooter(session, settings.emergencyStopMode),
        ],
      ),
    );
  }

  Widget _buildChallengeStage(
    ActiveSessionModel session,
    UserSettingsModel settings,
  ) {
    final total = session.challenges.length;
    final idx = session.currentChallengeIndex.clamp(0, total - 1);
    final current = session.challenges[idx];
    final alarm = _findAlarm(session);
    final scheme = Theme.of(context).colorScheme;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _onChallengeActivity(settings),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF16161A),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF26262E)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.alarmLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: RizeColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          total > 1
                              ? 'Stage ${idx + 1}/$total · ${current.type.title}'
                              : current.type.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _OledPill(
                    icon: _audioResumedByTimeout
                        ? Icons.volume_up_rounded
                        : Icons.timer_outlined,
                    label: _audioResumedByTimeout
                        ? 'IDLE'
                        : '${_idleSecondsLeft}s',
                    color: _audioResumedByTimeout
                        ? RizeColors.error
                        : (_idleSecondsLeft <= 10
                            ? RizeColors.warning
                            : scheme.primary),
                  ),
                  if ((alarm?.snoozeEnabled ?? true) &&
                      session.snoozeCount < (alarm?.maxSnoozeCount ?? 2)) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Snooze',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _handleSnoozeRequest(session, alarm),
                      icon: const Icon(
                        Icons.snooze_rounded,
                        color: RizeColors.warning,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_audioResumedByTimeout) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: RizeColors.error.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: RizeColors.error.withValues(alpha: 0.45),
                  ),
                ),
                child: const Text(
                  'Inactivity timeout reached — alarm sound resumed!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: RizeColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (total > 1) ...[
              const SizedBox(height: 10),
              Row(
                children: List.generate(total, (i) {
                  final done = i < idx;
                  final active = i == idx;
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: i < total - 1 ? 6 : 0),
                      height: 4,
                      decoration: BoxDecoration(
                        color: done
                            ? RizeColors.success
                            : (active
                                ? scheme.primary
                                : const Color(0xFF26262E)),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  );
                }),
              ),
            ],
            const SizedBox(height: 12),
            Expanded(
              child: ChallengeEngine.buildChallenge(
                key: ValueKey('ring_${session.alarmId}_$idx'),
                config: current,
                initialProgress: session.currentChallengeProgress,
                onProgressChanged: (progress) {
                  _onChallengeActivity(settings);
                  if (settings.useChallengeSoundEffects) {
                    _bridge.playChallengeSoundEffect(correct: true);
                  }
                  ref.read(activeSessionProvider.notifier).updateProgress(
                        session.copyWith(currentChallengeProgress: progress),
                      );
                },
                onCompleted: (meta) => _onChallengeCompleted(session, meta),
              ),
            ),
            const SizedBox(height: 8),
            _buildEmergencyFooter(session, settings.emergencyStopMode),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyFooter(
    ActiveSessionModel session,
    EmergencyStopMode mode,
  ) {
    switch (mode) {
      case EmergencyStopMode.disabled:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Text(
            'Strict Mode · Complete the challenge to dismiss',
            style: TextStyle(
              color: RizeColors.textSecondary,
              fontSize: 11.5,
            ),
          ),
        );
      case EmergencyStopMode.shake50:
        return TextButton.icon(
          onPressed: () {
            _bridge.setChallengeAudioPaused(false);
            setState(() => _stage = _RingingStage.emergencyShake);
          },
          icon: const Icon(
            Icons.vibration_rounded,
            size: 16,
            color: RizeColors.textSecondary,
          ),
          label: const Text(
            'Emergency stop (50 shakes)',
            style: TextStyle(
              color: RizeColors.textSecondary,
              fontSize: 12,
            ),
          ),
        );
      case EmergencyStopMode.hold3s:
      case EmergencyStopMode.hold15s:
        final secs = mode == EmergencyStopMode.hold15s ? 15 : 3;
        return GestureDetector(
          onLongPressStart: (_) => _startEmergencyHold(session, secs),
          onLongPressEnd: (_) => _cancelEmergencyHold(),
          onLongPressCancel: _cancelEmergencyHold,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_holdProgress > 0) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: _holdProgress,
                    minHeight: 4,
                    color: RizeColors.error,
                    backgroundColor: const Color(0xFF26262E),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'Hold for ${secs}s for emergency stop',
                  style: const TextStyle(
                    color: RizeColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildEmergencyShakeStage(ActiveSessionModel session) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Emergency Stop Fallback',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _stage = _RingingStage.solvingChallenge),
                child: const Text('Back'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ShakeChallengeWidget(
              config: const ChallengeConfig(
                type: ChallengeType.shake,
                difficulty: ChallengeDifficulty.medium,
                count: 50,
              ),
              initialProgress: const {},
              onProgressChanged: (_) {},
              onCompleted: (_) => _executeEmergencyStop(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSnoozeChallengeStage(ActiveSessionModel session) {
    final alarm = _findAlarm(session);
    final snoozeMins = alarm?.snoozeDurationMinutes ?? 5;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Verify Before Snooze',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _stage = _RingingStage.solvingChallenge),
                child: const Text('Back to Alarm'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ChallengeEngine.buildChallenge(
              key: const ValueKey('snooze_gate'),
              config: const ChallengeConfig(
                type: ChallengeType.math,
                difficulty: ChallengeDifficulty.easy,
                count: 1,
              ),
              onProgressChanged: (_) {},
              onCompleted: (_) async {
                await _bridge.setChallengeAudioPaused(false);
                await _bridge.setRingBackLock(false);
                await ref
                    .read(activeSessionProvider.notifier)
                    .snoozeAlarm(snoozeMins);
                if (mounted) _exitRinging();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVictory(UserSettingsModel settings) {
    final scheme = Theme.of(context).colorScheme;
    final hasChecklist = _victoryChecklist.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          Container(
            width: 98,
            height: 98,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: RizeColors.success.withValues(alpha: 0.14),
              border: Border.all(color: RizeColors.success, width: 2),
            ),
            child: const Icon(
              Icons.wb_sunny_rounded,
              size: 48,
              color: RizeColors.success,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "YOU'RE AWAKE!",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 1.0,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          const Text(
            'Alarm dismissed. Have a productive morning.',
            style: TextStyle(fontSize: 14.5, color: RizeColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          if (settings.postWakeCheckEnabled) ...[
            const SizedBox(height: 12),
            _OledPill(
              icon: Icons.verified_user_outlined,
              label:
                  'Still-awake check in ${settings.postWakeCheckDelayMinutes}m',
              color: scheme.primary,
            ),
          ],
          if (_victoryMemo != null) ...[
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF16161A),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF26262E)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.sticky_note_2_outlined,
                    color: scheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Alarm Memo',
                          style: TextStyle(
                            color: RizeColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _victoryMemo!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (hasChecklist) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF16161A),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF26262E)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Morning Routine Checklist',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${_checkedRoutineIndices.length}/${_victoryChecklist.length}',
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ..._victoryChecklist.asMap().entries.map((entry) {
                    final checked =
                        _checkedRoutineIndices.contains(entry.key);
                    return InkWell(
                      onTap: () => _toggleRoutineItem(entry.key),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: checked
                                    ? RizeColors.success
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: checked
                                      ? RizeColors.success
                                      : const Color(0xFF3A3A46),
                                  width: 1.6,
                                ),
                              ),
                              child: checked
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: Colors.black,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                entry.value,
                                style: TextStyle(
                                  color: checked
                                      ? RizeColors.textSecondary
                                      : Colors.white,
                                  fontSize: 14.5,
                                  decoration: checked
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          RizePrimaryButton(
            label: 'Return Home',
            icon: Icons.home_rounded,
            onPressed: _exitRinging,
          ),
        ],
      ),
    );
  }
}

class _OledPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _OledPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

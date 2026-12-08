import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/permissions/permission_models.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/core/utils/alarm_calculator.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/alarm_history_model.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/models/user_settings_model.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/features/alarms/alarm_mission_screen.dart';
import 'package:rize/features/alarms/alarm_snooze_screen.dart';
import 'package:rize/features/challenges/math/math_challenge_widget.dart';
import 'package:rize/features/challenges/typing/typing_challenge_widget.dart';
import 'package:rize/features/dashboard/dashboard_screen.dart';
import 'package:rize/features/dashboard/widgets/alarm_card.dart';
import 'package:rize/features/onboarding/onboarding_screen.dart';
import 'package:rize/features/permissions/permissions_screen.dart';
import 'package:rize/shared/widgets/rize_logo.dart';

void main() {
  testWidgets('RizeLogo renders wordmark in dark and light themes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: RizeTheme.dark(),
        home: const Scaffold(
          body: Center(child: RizeLogo(size: 80, showWordmark: true)),
        ),
      ),
    );
    expect(find.text('RIZE'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: RizeTheme.light(),
        home: const Scaffold(
          body: Center(child: RizeLogo(size: 80, showWordmark: true)),
        ),
      ),
    );
    expect(find.text('RIZE'), findsOneWidget);
  });

  testWidgets('MathChallengeWidget displays problem and keypad', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: RizeTheme.dark(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: MathChallengeWidget(
              config: const ChallengeConfig(
                type: ChallengeType.math,
                difficulty: ChallengeDifficulty.easy,
                count: 2,
              ),
              initialProgress: const {'solvedCount': 0, 'expression': '12 + 8', 'answer': 20},
              onProgressChanged: (_) {},
              onCompleted: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('12 + 8 = ?'), findsOneWidget);
    expect(find.text('SUBMIT ANSWER'), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.tap(find.text('0'));
    await tester.pump();
    expect(find.text('20'), findsOneWidget);
  });

  test('AlarmModel round-trips vibrationPattern, snoozeEnabled, isQuickNap, and routineChecklist', () {
    final alarm = AlarmModel(
      id: 'a1',
      nativeId: 101,
      label: 'Morning Focus',
      hour: 6,
      minute: 15,
      isQuickNap: true,
      skipUntilMillis: 9999999999999,
      vibrate: true,
      vibrationPattern: VibrationPattern.heartbeat,
      snoozeEnabled: false,
      showMemoAfterAlarm: true,
      routineChecklist: const ['Drink water', 'Stretch 2 min'],
      challenges: const [
        ChallengeConfig(
          type: ChallengeType.typing,
          difficulty: ChallengeDifficulty.hard,
          count: 1,
        ),
      ],
      createdAtMillis: 1000,
      updatedAtMillis: 2000,
    );

    final decoded = AlarmModel.fromJson(alarm.toJson());
    expect(decoded.vibrationPattern, VibrationPattern.heartbeat);
    expect(decoded.snoozeEnabled, false);
    expect(decoded.isQuickNap, true);
    expect(decoded.skipUntilMillis, 9999999999999);
    expect(decoded.routineChecklist, const ['Drink water', 'Stretch 2 min']);
    expect(decoded.challenges.first.type, ChallengeType.typing);
    expect(decoded.primaryDifficulty, ChallengeDifficulty.hard);
  });

  test('AlarmCalculator skips next occurrence when skipUntilMillis is set', () {
    final now = DateTime(2026, 6, 1, 22, 0); // Monday 10 PM
    final dailyAlarm = AlarmModel(
      id: 'daily',
      nativeId: 500,
      label: 'Daily',
      hour: 6,
      minute: 0,
      repeatDays: const [1, 2, 3, 4, 5, 6, 7],
      createdAtMillis: now.millisecondsSinceEpoch,
      updatedAtMillis: now.millisecondsSinceEpoch,
    );

    final unskipped = AlarmCalculator.nextTriggerTime(dailyAlarm, now: now)!;
    expect(unskipped.day, 2); // Tuesday 6:00 AM

    final skippedAlarm = dailyAlarm.copyWith(
      skipUntilMillis: unskipped.millisecondsSinceEpoch + 60000,
    );
    final skippedNext = AlarmCalculator.nextTriggerTime(skippedAlarm, now: now)!;
    expect(skippedNext.day, 3); // Wednesday 6:00 AM
  });

  test('UserSettingsModel round-trips new reliability settings JSON', () {
    const settings = UserSettingsModel(
      useBuiltInSpeaker: false,
      enforceVolumeFloor: true,
      minVolumeFloorPercent: 80,
      postWakeCheckEnabled: true,
      postWakeCheckDelayMinutes: 5,
      emergencyStopMode: EmergencyStopMode.shake50,
    );

    final decoded = UserSettingsModel.fromJson(settings.toJson());
    expect(decoded.useBuiltInSpeaker, false);
    expect(decoded.enforceVolumeFloor, true);
    expect(decoded.minVolumeFloorPercent, 80);
    expect(decoded.postWakeCheckEnabled, true);
    expect(decoded.postWakeCheckDelayMinutes, 5);
    expect(decoded.emergencyStopMode, EmergencyStopMode.shake50);
  });

  test('AlarmHistoryModel round-trips routine completion counts', () {
    const entry = AlarmHistoryModel(
      id: 'h1',
      alarmId: 'a1',
      alarmLabel: 'Wake',
      scheduledTimeMillis: 1000,
      challengeTypes: [ChallengeType.math],
      difficulty: ChallengeDifficulty.medium,
      status: AlarmOutcomeStatus.completed,
      routineCompletedCount: 2,
      routineTotalCount: 3,
    );

    final decoded = AlarmHistoryModel.fromMap(entry.toMap());
    expect(decoded.routineCompletedCount, 2);
    expect(decoded.routineTotalCount, 3);
  });

  test('TimeFormatter.formatVerboseCountdown formats hours and minutes cleanly', () {
    expect(
      TimeFormatter.formatVerboseCountdown(const Duration(hours: 7, minutes: 8)),
      '7 hours 8 minutes',
    );
    expect(
      TimeFormatter.formatVerboseCountdown(const Duration(hours: 1, minutes: 1)),
      '1 hour 1 minute',
    );
    expect(
      TimeFormatter.formatVerboseCountdown(const Duration(minutes: 45)),
      '45 minutes',
    );
  });

  testWidgets('AlarmCard renders sleek reference layout, badges, and toggles switch', (tester) async {
    bool? toggledValue;
    var tapped = false;
    final alarm = AlarmModel(
      id: 'a2',
      nativeId: 102,
      label: 'Weekdays alarm',
      hour: 6,
      minute: 0,
      repeatDays: const [1, 2, 3, 4, 5, 6, 7],
      skipUntilMillis: DateTime.now().add(const Duration(days: 2)).millisecondsSinceEpoch,
      snoozeEnabled: false,
      vibrate: true,
      challenges: const [
        ChallengeConfig(
          type: ChallengeType.math,
          difficulty: ChallengeDifficulty.medium,
          count: 3,
        ),
      ],
      createdAtMillis: 1000,
      updatedAtMillis: 1000,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: RizeTheme.dark(),
        home: Scaffold(
          body: AlarmCard(
            alarm: alarm,
            use24Hour: false,
            onToggle: (v) => toggledValue = v,
            onQuickUpdate: (_) {},
            onTap: () => tapped = true,
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('Every day'), findsOneWidget);
    expect(find.text('Skipping next'), findsOneWidget);
    expect(find.text('6:00'), findsOneWidget);
    expect(find.text('am'), findsOneWidget);
    expect(find.textContaining('Weekdays alarm · Math · Medium · No snooze'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(toggledValue, false);

    await tester.tap(find.text('6:00'));
    await tester.pump();
    expect(tapped, true);
  });

  test('AlarmModel round-trips showMemoAfterAlarm and memo safely', () {
    final alarm = AlarmModel(
      id: 'a3',
      nativeId: 103,
      label: 'Gym',
      hour: 5,
      minute: 30,
      showMemoAfterAlarm: true,
      memo: 'Drink 500ml water immediately',
      createdAtMillis: 1000,
      updatedAtMillis: 1000,
    );

    final decoded = AlarmModel.fromJson(alarm.toJson());
    expect(decoded.showMemoAfterAlarm, true);
    expect(decoded.memo, 'Drink 500ml water immediately');

    final legacyJson = alarm.toJson()
      ..remove('showMemoAfterAlarm')
      ..remove('memo');
    final legacyDecoded = AlarmModel.fromJson(legacyJson);
    expect(legacyDecoded.showMemoAfterAlarm, false);
    expect(legacyDecoded.memo, isNull);
  });

  test('VibrationPattern resolves all 13 patterns including Basic fallback', () {
    expect(VibrationPattern.values.length, 13);
    expect(VibrationPattern.fromId('pulse').label, 'Basic');
    expect(VibrationPattern.fromId('zigzigzig').label, 'Zig-Zig-Zig');
    expect(VibrationPattern.fromId('waltz').label, 'Waltz');
    expect(VibrationPattern.fromId('unknown_id'), VibrationPattern.pulse);
  });

  testWidgets('AlarmSnoozeScreen updates interval and repeat options', (tester) async {
    AlarmSnoozeResult? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: RizeTheme.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await Navigator.of(context).push<AlarmSnoozeResult>(
                  MaterialPageRoute(
                    builder: (_) => const AlarmSnoozeScreen(
                      initialEnabled: false,
                      initialDurationMinutes: 5,
                      initialMaxSnoozeCount: 99,
                      initialChallengeBeforeSnooze: false,
                    ),
                  ),
                );
              },
              child: const Text('Open Snooze'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Snooze'));
    await tester.pumpAndSettle();

    expect(find.text('Enable snooze'), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 minutes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.enabled, true);
    expect(result!.durationMinutes, 10);
    expect(result!.maxSnoozeCount, 99);
  });

  testWidgets('AlarmMissionScreen renders reorderable challenges and drag handles', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: RizeTheme.dark(),
        home: const AlarmMissionScreen(
          initialRandomSelection: false,
          initialRandomizeOrder: false,
          initialChallenges: [
            ChallengeConfig(
              type: ChallengeType.math,
              difficulty: ChallengeDifficulty.medium,
              count: 5,
            ),
            ChallengeConfig(
              type: ChallengeType.shake,
              difficulty: ChallengeDifficulty.easy,
              count: 20,
            ),
          ],
        ),
      ),
    );

    expect(find.text('Random challenge'), findsOneWidget);
    expect(find.text('Math'), findsOneWidget);
    expect(find.text('Shake'), findsOneWidget);
    expect(find.byType(ReorderableDragStartListener), findsNWidgets(2));
    expect(find.text('Add Challenge'), findsOneWidget);
  });

  testWidgets('TypingChallengeWidget built-in lock keyboard completes passage',
      (tester) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: RizeTheme.dark(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: TypingChallengeWidget(
              config: const ChallengeConfig(
                type: ChallengeType.typing,
                difficulty: ChallengeDifficulty.easy,
                count: 1,
                accuracyThreshold: 90,
              ),
              initialProgress: const {'passage': 'Hi.'},
              forceBuiltInKeyboard: true,
              onProgressChanged: (_) {},
              onCompleted: (_) => completed = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Phone locked — using built-in keyboard'), findsOneWidget);
    await tester.tap(find.text('H'));
    await tester.pump();
    await tester.tap(find.text('i'));
    await tester.pump();
    await tester.tap(find.text('.'));
    await tester.pump();
    expect(completed, true);
  });

  testWidgets('DashboardScreen Quick Nap creates NAP alarm and swipe-to-delete supports UNDO',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          alarmsProvider.overrideWith(_FakeAlarmsNotifier.new),
          settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          permissionProvider.overrideWith(_FakePermissionNotifier.new),
        ],
        child: MaterialApp(
          theme: RizeTheme.dark(),
          home: DashboardScreen(onSwitchTab: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quick Nap'), findsOneWidget);
    expect(find.text('+15m'), findsOneWidget);
    expect(find.text('No upcoming alarms'), findsOneWidget);

    await tester.tap(find.text('+15m'));
    await tester.pumpAndSettle();

    expect(find.text('NAP'), findsOneWidget);
    expect(find.textContaining('Power Nap (15m) set for'), findsOneWidget);
    expect(find.byType(AlarmCard), findsOneWidget);

    // Swipe left to delete and tap UNDO
    await tester.drag(find.byType(Dismissible).first, const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('NAP'), findsNothing);
    expect(find.text('UNDO'), findsOneWidget);

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();

    expect(find.text('NAP'), findsOneWidget);
  });

  testWidgets('PermissionsScreen displays why each permission is needed',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          permissionProvider.overrideWith(_FakePermissionNotifier.new),
        ],
        child: MaterialApp(
          theme: RizeTheme.dark(),
          home: const PermissionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Why RIZE requests each permission'), findsOneWidget);
    expect(find.textContaining('post-wake "Are you awake?" check-in'),
        findsOneWidget);
    expect(find.textContaining('overnight Doze mode'), findsOneWidget);
    expect(find.textContaining('top of your lock screen'), findsOneWidget);
  });

  testWidgets('OnboardingScreen explains how RIZE works on first slide',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          permissionProvider.overrideWith(_FakePermissionNotifier.new),
        ],
        child: MaterialApp(
          theme: RizeTheme.dark(),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('01 / HOW RIZE WORKS'), findsOneWidget);
    expect(find.text('Pick a time & wake-up mission'), findsOneWidget);
    expect(find.text('RIZE rings over the lock screen'), findsOneWidget);
    expect(find.text('Solve to silence & check in'), findsOneWidget);
  });
}

class _FakeAlarmsNotifier extends AlarmsNotifier {
  final List<AlarmModel> _items = [];

  @override
  Future<List<AlarmModel>> build() async => List.unmodifiable(_items);

  @override
  Future<void> refresh() async {
    state = AsyncValue.data(List.unmodifiable(_items));
  }

  @override
  Future<void> saveAlarm(AlarmModel alarm) async {
    _items.removeWhere((a) => a.id == alarm.id);
    _items.add(alarm);
    state = AsyncValue.data(List.unmodifiable(_items));
  }

  @override
  Future<void> deleteAlarm(AlarmModel alarm) async {
    _items.removeWhere((a) => a.id == alarm.id);
    state = AsyncValue.data(List.unmodifiable(_items));
  }
}

class _FakeSettingsNotifier extends SettingsNotifier {
  @override
  UserSettingsModel build() => const UserSettingsModel();
}

class _FakePermissionNotifier extends PermissionNotifier {
  @override
  RizePermissionSnapshot build() => const RizePermissionSnapshot(
        exactAlarm: PermissionStatusState.enabled,
        notifications: PermissionStatusState.enabled,
        overlay: PermissionStatusState.enabled,
        fullScreenIntent: PermissionStatusState.enabled,
        batteryOptimization: PermissionStatusState.enabled,
        camera: PermissionStatusState.enabled,
        sdkInt: 37,
      );

  @override
  Future<RizePermissionSnapshot> refresh() async => state;
}


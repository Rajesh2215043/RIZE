import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/sound_catalog.dart';
import 'package:rize/core/errors/app_exception.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/core/utils/alarm_calculator.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/models/user_settings_model.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/features/alarms/alarm_mission_screen.dart';
import 'package:rize/features/alarms/alarm_snooze_screen.dart';
import 'package:rize/features/alarms/alarm_vibration_screen.dart';
import 'package:rize/features/alarms/widgets/day_selector.dart';
import 'package:rize/features/sounds/sound_library_screen.dart';
import 'package:uuid/uuid.dart';

class AlarmEditorScreen extends ConsumerStatefulWidget {
  final AlarmModel? existingAlarm;

  const AlarmEditorScreen({super.key, this.existingAlarm});

  @override
  ConsumerState<AlarmEditorScreen> createState() => _AlarmEditorScreenState();
}

class _AlarmEditorScreenState extends ConsumerState<AlarmEditorScreen> {
  static const _uuid = Uuid();
  static const _suggestedRoutineSteps = [
    'Drink water',
    'Make bed',
    'Stretch 2 min',
    'Splash cold water',
  ];

  late final TextEditingController _labelController;
  late final TextEditingController _memoController;
  late final TextEditingController _checklistInputController;
  late FixedExtentScrollController _hourWheelController;
  late FixedExtentScrollController _minuteWheelController;
  late FixedExtentScrollController _periodWheelController;

  late int _hour24;
  late int _minute;
  late List<int> _repeatDays;
  DateTime? _oneTimeDate;
  late String _soundId;
  String? _customSoundUri;
  String? _customSoundName;
  late double _volume;
  late bool _vibrate;
  late VibrationPattern _vibrationPattern;
  late bool _gradualVolume;
  late List<ChallengeConfig> _challenges;
  late bool _randomizeOrder;
  late bool _randomSelection;
  late bool _snoozeEnabled;
  late int _snoozeDuration;
  late int _maxSnoozeCount;
  late bool _challengeBeforeSnooze;
  late bool _showMemoAfterAlarm;
  late List<String> _routineChecklist;
  bool _saving = false;

  bool get _isEditing => widget.existingAlarm != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAlarm;
    final settings = ref.read(settingsProvider);

    _labelController = TextEditingController(
      text: existing?.label ?? 'Morning Wake-Up',
    );
    _memoController = TextEditingController(
      text: existing?.memo ?? '',
    );
    _checklistInputController = TextEditingController();
    _hour24 = existing?.hour ?? 6;
    _minute = existing?.minute ?? 0;
    _repeatDays = [...(existing?.repeatDays ?? const [])];
    _oneTimeDate = existing?.oneTimeDateMillis != null
        ? DateTime.fromMillisecondsSinceEpoch(existing!.oneTimeDateMillis!)
        : null;
    _soundId = existing?.soundId ?? settings.defaultSoundId;
    _customSoundUri = existing?.customSoundUri;
    _customSoundName = existing?.customSoundName;
    _volume = existing?.volume ?? settings.defaultVolume;
    _vibrate = existing?.vibrate ?? settings.defaultVibrate;
    _vibrationPattern =
        existing?.vibrationPattern ?? settings.defaultVibrationPattern;
    _gradualVolume = existing?.gradualVolume ?? settings.defaultGradualVolume;
    _challenges = existing != null
        ? [...existing.challenges]
        : [
            ChallengeConfig.defaultsFor(
              settings.defaultChallengeType,
              difficulty: settings.defaultDifficulty,
              accuracyThreshold: settings.defaultTypingAccuracy,
            ).copyWith(
              count: settings.defaultChallengeType == ChallengeType.math ||
                      settings.defaultChallengeType == ChallengeType.memory ||
                      settings.defaultChallengeType == ChallengeType.pattern
                  ? settings.defaultChallengeCount
                  : settings.defaultChallengeType.defaultCount,
            ),
          ];
    _randomizeOrder = existing?.randomizeChallengeOrder ?? false;
    _randomSelection =
        existing?.randomChallengeSelection ?? settings.defaultRandomChallenge;
    _snoozeEnabled = existing?.snoozeEnabled ?? settings.defaultSnoozeEnabled;
    _snoozeDuration =
        existing?.snoozeDurationMinutes ?? settings.defaultSnoozeDurationMinutes;
    _maxSnoozeCount = existing?.maxSnoozeCount ?? 2;
    _challengeBeforeSnooze = existing?.challengeBeforeSnooze ?? false;
    _showMemoAfterAlarm = existing?.showMemoAfterAlarm ?? false;
    _routineChecklist = [...(existing?.routineChecklist ?? const [])];

    final use24 = settings.use24HourFormat;
    _hourWheelController = FixedExtentScrollController(
      initialItem: use24 ? _hour24 : ((_hour24 % 12 == 0 ? 12 : _hour24 % 12) - 1),
    );
    _minuteWheelController = FixedExtentScrollController(initialItem: _minute);
    _periodWheelController =
        FixedExtentScrollController(initialItem: _hour24 >= 12 ? 1 : 0);
  }

  @override
  void dispose() {
    _labelController.dispose();
    _memoController.dispose();
    _checklistInputController.dispose();
    _hourWheelController.dispose();
    _minuteWheelController.dispose();
    _periodWheelController.dispose();
    super.dispose();
  }

  IconData _iconFor(ChallengeType type) => switch (type) {
        ChallengeType.math => Icons.calculate_rounded,
        ChallengeType.typing => Icons.keyboard_rounded,
        ChallengeType.memory => Icons.grid_view_rounded,
        ChallengeType.pattern => Icons.auto_awesome_mosaic_rounded,
        ChallengeType.slidingPuzzle => Icons.extension_rounded,
        ChallengeType.shake => Icons.vibration_rounded,
        ChallengeType.qr => Icons.qr_code_scanner_rounded,
      };

  Color _badgeColorFor(ChallengeType type) => switch (type) {
        ChallengeType.math => const Color(0xFF5B5CE6),
        ChallengeType.typing => const Color(0xFF0EA5E9),
        ChallengeType.memory => const Color(0xFF10B981),
        ChallengeType.pattern => const Color(0xFFF59E0B),
        ChallengeType.slidingPuzzle => const Color(0xFFEC4899),
        ChallengeType.shake => const Color(0xFFEF4444),
        ChallengeType.qr => const Color(0xFF8B5CF6),
      };

  void _onHourWheelChanged(int index, bool use24Hour) {
    setState(() {
      if (use24Hour) {
        _hour24 = index % 24;
      } else {
        final isPm = _hour24 >= 12;
        final h12 = (index % 12) + 1;
        if (isPm) {
          _hour24 = h12 == 12 ? 12 : h12 + 12;
        } else {
          _hour24 = h12 == 12 ? 0 : h12;
        }
      }
    });
  }

  void _onPeriodWheelChanged(int index) {
    setState(() {
      final isPm = index % 2 == 1;
      final h12 = _hour24 % 12 == 0 ? 12 : _hour24 % 12;
      _hour24 = isPm ? (h12 == 12 ? 12 : h12 + 12) : (h12 == 12 ? 0 : h12);
    });
  }

  void _addChecklistStep(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (_routineChecklist.contains(trimmed)) return;
    setState(() {
      _routineChecklist.add(trimmed);
      _checklistInputController.clear();
    });
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _oneTimeDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _repeatDays = const [];
        _oneTimeDate = picked;
      });
    }
  }

  Future<void> _openMissionScreen() async {
    final result = await Navigator.of(context).push<AlarmMissionResult>(
      MaterialPageRoute(
        builder: (_) => AlarmMissionScreen(
          initialRandomSelection: _randomSelection,
          initialRandomizeOrder: _randomizeOrder,
          initialChallenges: _challenges,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _randomSelection = result.randomSelection;
        _randomizeOrder = result.randomizeOrder;
        _challenges = result.challenges;
      });
    }
  }

  Future<void> _openSoundScreen() async {
    final result = await Navigator.of(context).push<SoundSelectionResult>(
      MaterialPageRoute(
        builder: (_) => SoundLibraryScreen(
          selectionMode: true,
          initialSoundId: _soundId,
          initialCustomUri: _customSoundUri,
          initialCustomName: _customSoundName,
          initialVolume: _volume <= 0.01 ? 0.85 : _volume,
          initialGradualVolume: _gradualVolume,
          initialSoundEnabled: _volume > 0.01,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _soundId = result.sound.id;
        _customSoundUri = result.sound.customUri;
        _customSoundName = result.sound.isCustom ? result.sound.name : null;
        _volume = result.soundEnabled ? result.volume : 0.0;
        _gradualVolume = result.gradualVolume;
      });
    }
  }

  Future<void> _openVibrationScreen() async {
    final result = await Navigator.of(context).push<AlarmVibrationResult>(
      MaterialPageRoute(
        builder: (_) => AlarmVibrationScreen(
          initialEnabled: _vibrate,
          initialPattern: _vibrationPattern,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _vibrate = result.enabled;
        _vibrationPattern = result.pattern;
      });
    }
  }

  Future<void> _openSnoozeScreen() async {
    final result = await Navigator.of(context).push<AlarmSnoozeResult>(
      MaterialPageRoute(
        builder: (_) => AlarmSnoozeScreen(
          initialEnabled: _snoozeEnabled,
          initialDurationMinutes: _snoozeDuration,
          initialMaxSnoozeCount: _maxSnoozeCount,
          initialChallengeBeforeSnooze: _challengeBeforeSnooze,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _snoozeEnabled = result.enabled;
        _snoozeDuration = result.durationMinutes;
        _maxSnoozeCount = result.maxSnoozeCount;
        _challengeBeforeSnooze = result.challengeBeforeSnooze;
      });
    }
  }

  Future<void> _pickDifficultyQuick() async {
    final scheme = Theme.of(context).colorScheme;
    final current = _challenges.isNotEmpty
        ? _challenges.first.difficulty
        : ChallengeDifficulty.medium;
    final picked = await showModalBottomSheet<ChallengeDifficulty>(
      context: context,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Challenge Difficulty',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              ...ChallengeDifficulty.values.map((d) {
                final selected = d == current;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    d.label,
                    style: TextStyle(
                      color: selected ? scheme.primary : scheme.onSurface,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  trailing: selected
                      ? Icon(Icons.check_rounded, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.pop(ctx, d),
                );
              }),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        if (_challenges.isEmpty) {
          _challenges = [
            ChallengeConfig(type: ChallengeType.math, difficulty: picked),
          ];
        } else {
          _challenges =
              _challenges.map((c) => c.copyWith(difficulty: picked)).toList();
        }
      });
    }
  }

  AlarmModel _buildDraftAlarm() {
    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    return AlarmModel(
      id: widget.existingAlarm?.id ?? _uuid.v4(),
      nativeId:
          widget.existingAlarm?.nativeId ?? AlarmsNotifier.generateNativeId(),
      label: _labelController.text.trim().isEmpty
          ? 'Wake Up'
          : _labelController.text.trim(),
      hour: _hour24,
      minute: _minute,
      repeatDays: _repeatDays,
      oneTimeDateMillis:
          _repeatDays.isEmpty ? _oneTimeDate?.millisecondsSinceEpoch : null,
      skipUntilMillis: widget.existingAlarm?.skipUntilMillis,
      isEnabled: true,
      isQuickNap: widget.existingAlarm?.isQuickNap ?? false,
      soundId: _soundId,
      customSoundUri: _customSoundUri,
      customSoundName: _customSoundName,
      volume: _volume,
      vibrate: _vibrate,
      vibrationPattern: _vibrationPattern,
      gradualVolume: _gradualVolume,
      challenges: _challenges.isEmpty
          ? const [ChallengeConfig(type: ChallengeType.math, count: 3)]
          : _challenges,
      randomizeChallengeOrder: _randomizeOrder,
      randomChallengeSelection: _randomSelection,
      snoozeEnabled: _snoozeEnabled,
      snoozeDurationMinutes: _snoozeDuration,
      maxSnoozeCount: _maxSnoozeCount,
      challengeBeforeSnooze: _challengeBeforeSnooze,
      showMemoAfterAlarm: _showMemoAfterAlarm,
      memo: _memoController.text.trim(),
      routineChecklist: [..._routineChecklist],
      createdAtMillis: widget.existingAlarm?.createdAtMillis ?? nowMillis,
      updatedAtMillis: nowMillis,
    );
  }

  Future<void> _onSavePressed() async {
    await ref.read(permissionProvider.notifier).refresh();
    final draft = _buildDraftAlarm();

    setState(() => _saving = true);
    try {
      await ref.read(alarmsProvider.notifier).saveAlarm(draft);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: RizeColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _onDeletePressed() async {
    final existing = widget.existingAlarm;
    if (existing == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Alarm?'),
        content: Text('Delete "${existing.label}"? This cannot be undone.'),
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
    if (ok == true && mounted) {
      await ref.read(alarmsProvider.notifier).deleteAlarm(existing);
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final use24 = settings.use24HourFormat;
    final scheme = Theme.of(context).colorScheme;
    final draft = _buildDraftAlarm();
    final nextTrigger = AlarmCalculator.nextTriggerTime(draft);
    final countdownHeadline = nextTrigger == null
        ? 'Alarm ready'
        : 'Alarm in ${TimeFormatter.formatVerboseCountdown(nextTrigger.difference(DateTime.now()))}';

    final sound = SoundCatalog.findById(
      _soundId,
      customUri: _customSoundUri,
      customName: _customSoundName,
    );
    final primaryChallenge = _challenges.isNotEmpty
        ? _challenges.first
        : const ChallengeConfig(type: ChallengeType.math);
    final missionLabel = _randomSelection
        ? 'Random'
        : _challenges.length > 1
            ? '${primaryChallenge.type.title} +${_challenges.length - 1}'
            : primaryChallenge.type.title;

    final scheduleHeader = _repeatDays.isEmpty && _oneTimeDate != null
        ? DateFormat('EEE, MMM d').format(_oneTimeDate!)
        : TimeFormatter.formatRepeatDays(_repeatDays);

    final isDaytime = _hour24 >= 5 && _hour24 < 18;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit alarm' : 'New alarm'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete alarm',
              onPressed: _onDeletePressed,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: RizeColors.error,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Align(
                key: ValueKey(countdownHeadline),
                alignment: Alignment.centerLeft,
                child: Text(
                  countdownHeadline,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.3,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Inline Time Wheel Picker Card
          Container(
            height: 224,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              children: [
                Center(
                  child: Container(
                    height: 46,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF28282D),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 8,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Icon(
                      isDaytime
                          ? Icons.wb_sunny_rounded
                          : Icons.nights_stay_rounded,
                      key: ValueKey(isDaytime),
                      color: scheme.primary,
                      size: 28,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildWheel(
                          controller: _hourWheelController,
                          itemCount: use24 ? 24 : 12,
                          selectedIndex: use24
                              ? _hour24
                              : ((_hour24 % 12 == 0 ? 12 : _hour24 % 12) - 1),
                          labelBuilder: (i) => use24
                              ? i.toString().padLeft(2, '0')
                              : '${i + 1}',
                          onChanged: (i) => _onHourWheelChanged(i, use24),
                        ),
                      ),
                      Expanded(
                        child: _buildWheel(
                          controller: _minuteWheelController,
                          itemCount: 60,
                          selectedIndex: _minute,
                          labelBuilder: (i) => i.toString().padLeft(2, '0'),
                          onChanged: (i) => setState(() => _minute = i % 60),
                        ),
                      ),
                      if (!use24)
                        Expanded(
                          child: _buildWheel(
                            controller: _periodWheelController,
                            itemCount: 2,
                            selectedIndex: _hour24 >= 12 ? 1 : 0,
                            looping: false,
                            labelBuilder: (i) => i == 0 ? 'am' : 'pm',
                            onChanged: _onPeriodWheelChanged,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Repeat Days Card
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 18),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        scheduleHeader,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Pick one-time date',
                      visualDensity: VisualDensity.compact,
                      onPressed: _pickStartDate,
                      icon: Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: scheme.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DaySelector(
                  selectedDays: _repeatDays,
                  onChanged: (days) => setState(() {
                    _repeatDays = days;
                    if (days.isNotEmpty) _oneTimeDate = null;
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Alarm Label Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: TextField(
              controller: _labelController,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w500,
                color: scheme.onSurface,
              ),
              decoration: const InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
                hintText: 'Alarm name (e.g., Weekdays alarm)',
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Challenge / Mission Card
          Material(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: _openMissionScreen,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: Row(
                  children: [
                    Text(
                      'Challenge',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: _randomSelection
                                  ? scheme.primary
                                  : _badgeColorFor(primaryChallenge.type),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              _randomSelection
                                  ? Icons.shuffle_rounded
                                  : _iconFor(primaryChallenge.type),
                              size: 16,
                              color: _randomSelection
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              missionLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: RizeColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Grouped Sound, Vibration, Snooze, Difficulty Card
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                _EditorNavRow(
                  label: 'Sound',
                  value: _volume <= 0.01 ? 'Off (Vibrate only)' : sound.name,
                  valueMaxLines: 2,
                  onTap: _openSoundScreen,
                ),
                _EditorNavRow(
                  label: 'Vibration',
                  value: _vibrate ? _vibrationPattern.label : 'Off',
                  onTap: _openVibrationScreen,
                ),
                _EditorNavRow(
                  label: 'Snooze',
                  value: _snoozeEnabled
                      ? '$_snoozeDuration min · ${_maxSnoozeCount >= 99 ? 'Forever' : '${_maxSnoozeCount}x'}'
                      : 'Off',
                  onTap: _openSnoozeScreen,
                ),
                _EditorNavRow(
                  label: 'Difficulty',
                  value: primaryChallenge.difficulty.label,
                  onTap: _pickDifficultyQuick,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Post-Wake Memo & Routine Checklist Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Post-wake memo & routine',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w500,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Shown on your wake-up victory screen',
                            style: TextStyle(
                              color: RizeColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _showMemoAfterAlarm,
                      onChanged: (v) =>
                          setState(() => _showMemoAfterAlarm = v),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: _showMemoAfterAlarm
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.sticky_note_2_outlined,
                                    size: 19,
                                    color: RizeColors.textSecondary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _memoController,
                                      maxLines: 2,
                                      minLines: 1,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        color: scheme.onSurface,
                                      ),
                                      decoration: const InputDecoration(
                                        filled: false,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        hintText: 'Optional morning note',
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 18),
                              const Text(
                                'Morning Checklist',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: RizeColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ..._routineChecklist.asMap().entries.map((entry) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 18,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          entry.value,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => setState(
                                          () => _routineChecklist
                                              .removeAt(entry.key),
                                        ),
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: RizeColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _checklistInputController,
                                      onSubmitted: _addChecklistStep,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: scheme.onSurface,
                                      ),
                                      decoration: const InputDecoration(
                                        filled: false,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        hintText:
                                            '+ Add step (e.g., Drink water)',
                                        contentPadding:
                                            EdgeInsets.symmetric(vertical: 6),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Add checklist item',
                                    onPressed: () => _addChecklistStep(
                                      _checklistInputController.text,
                                    ),
                                    icon: Icon(
                                      Icons.add_circle_rounded,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: _suggestedRoutineSteps
                                    .where(
                                      (s) => !_routineChecklist.contains(s),
                                    )
                                    .map(
                                      (s) => ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          '+ $s',
                                          style: const TextStyle(fontSize: 11.5),
                                        ),
                                        onPressed: () => _addChecklistStep(s),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SizedBox(
            height: 54,
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _saving ? null : _onSavePressed,
              child: _saving
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: scheme.onPrimary,
                      ),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWheel({
    required FixedExtentScrollController controller,
    required int itemCount,
    required int selectedIndex,
    required String Function(int) labelBuilder,
    required ValueChanged<int> onChanged,
    bool looping = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: 42,
      perspective: 0.002,
      diameterRatio: 1.6,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: onChanged,
      childDelegate: looping
          ? ListWheelChildLoopingListDelegate(
              children: List.generate(itemCount, (i) {
                final isSelected = i == selectedIndex;
                return Center(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 120),
                    style: TextStyle(
                      fontSize: isSelected ? 24 : 19,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w400,
                      color: isSelected
                          ? scheme.onSurface
                          : RizeColors.textSecondary.withValues(alpha: 0.65),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    child: Text(labelBuilder(i)),
                  ),
                );
              }),
            )
          : ListWheelChildListDelegate(
              children: List.generate(itemCount, (i) {
                final isSelected = i == selectedIndex;
                return Center(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 120),
                    style: TextStyle(
                      fontSize: isSelected ? 22 : 18,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w400,
                      color: isSelected
                          ? scheme.onSurface
                          : RizeColors.textSecondary.withValues(alpha: 0.65),
                    ),
                    child: Text(labelBuilder(i)),
                  ),
                );
              }),
            ),
    );
  }
}

class _EditorNavRow extends StatelessWidget {
  final String label;
  final String value;
  final int valueMaxLines;
  final VoidCallback onTap;

  const _EditorNavRow({
    required this.label,
    required this.value,
    this.valueMaxLines = 1,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w500,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: valueMaxLines,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurface.withValues(alpha: 0.88),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: RizeColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

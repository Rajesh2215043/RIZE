import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/alarm_history_model.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/shared/widgets/rize_card.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Wake-Up Analytics')),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Failed to compute statistics: $err')),
        data: (history) {
          if (history.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.insights_rounded,
                      size: 56,
                      color: RizeColors.textSecondary,
                    ),
                    const SizedBox(height: 12),
                    Text('No Analytics Yet', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    const Text(
                      'Complete your first wake-up mission to unlock real streaks, dismissal times, and weekly charts.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: RizeColors.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }

          final total = history.length;
          final completed =
              history.where((h) => h.status == AlarmOutcomeStatus.completed).toList();
          final missed = history.where((h) => h.status == AlarmOutcomeStatus.missed).length;
          final totalSnoozes = history.fold<int>(0, (s, h) => s + h.snoozeCount);

          final avgSeconds = completed.isEmpty
              ? 0
              : (completed.fold<int>(0, (s, h) => s + h.completionDurationSeconds) /
                      completed.length)
                  .round();

          final streaks = _computeStreaks(history);
          final weeklyBars = _computeLast7Days(history);
          final challengeCounts = <ChallengeType, int>{};
          for (final item in completed) {
            for (final t in item.challengeTypes) {
              challengeCounts[t] = (challengeCounts[t] ?? 0) + 1;
            }
          }

          final routineDone = history.fold<int>(
            0,
            (s, h) => s + h.routineCompletedCount,
          );
          final routineTotal = history.fold<int>(
            0,
            (s, h) => s + h.routineTotalCount,
          );
          final routinePct = routineTotal > 0
              ? ((routineDone / routineTotal) * 100).round().clamp(0, 100)
              : 0;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      label: 'Current Streak',
                      value: '${streaks.$1}d',
                      icon: Icons.local_fire_department_rounded,
                      color: RizeColors.warning,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                      label: 'Best Streak',
                      value: '${streaks.$2}d',
                      icon: Icons.emoji_events_rounded,
                      color: RizeColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      label: 'Total Alarms',
                      value: '$total',
                      icon: Icons.alarm_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                      label: 'Successful',
                      value: '${completed.length}',
                      icon: Icons.check_circle_outline_rounded,
                      color: RizeColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      label: 'Missed',
                      value: '$missed',
                      icon: Icons.alarm_off_rounded,
                      color: RizeColors.error,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                      label: 'Total Snoozes',
                      value: '$totalSnoozes',
                      icon: Icons.snooze_rounded,
                      color: RizeColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              RizeCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Average Dismissal Time',
                          style: TextStyle(color: RizeColors.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          TimeFormatter.formatDurationSeconds(avgSeconds),
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ],
                    ),
                    Icon(
                      Icons.timer_outlined,
                      size: 32,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
              if (routineTotal > 0) ...[
                const SizedBox(height: 12),
                RizeCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Morning Routine Adherence',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '$routinePct%',
                            style: const TextStyle(
                              color: RizeColors.success,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$routineDone of $routineTotal post-wake checklist steps completed',
                        style: const TextStyle(
                          color: RizeColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: (routineDone / routineTotal).clamp(0.0, 1.0),
                          minHeight: 8,
                          color: RizeColors.success,
                          backgroundColor: RizeColors.borderSubtle,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              RizeCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Weekly Performance', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    const Text(
                      'Completed vs missed wake-ups over the last 7 days',
                      style: TextStyle(color: RizeColors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 145,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: weeklyBars.map((day) {
                          final maxVal = weeklyBars.fold<int>(
                              1, (m, d) => max(m, d.completed + d.missed));
                          final compRatio = day.completed / maxVal;
                          final missRatio = day.missed / maxVal;

                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Container(
                                      width: 20,
                                      decoration: BoxDecoration(
                                        color: RizeColors.bgSecondary,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          if (day.missed > 0)
                                            Container(
                                              height: (90 * missRatio).clamp(8.0, 90.0),
                                              decoration: BoxDecoration(
                                                color: RizeColors.error,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                            ),
                                          if (day.completed > 0)
                                            Container(
                                              height: (90 * compRatio).clamp(8.0, 90.0),
                                              decoration: BoxDecoration(
                                                color: Theme.of(context).colorScheme.primary,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  day.label,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: RizeColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              RizeCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Challenge Completions',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    if (challengeCounts.isEmpty)
                      const Text(
                        'No completed challenges recorded yet.',
                        style: TextStyle(color: RizeColors.textSecondary),
                      )
                    else
                      ...challengeCounts.entries.map((entry) {
                        final maxCount = challengeCounts.values.fold<int>(1, max);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(entry.key.title),
                                  Text('${entry.value}'),
                                ],
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: (entry.value / maxCount).clamp(0.0, 1.0),
                                  minHeight: 7,
                                  backgroundColor: RizeColors.borderSubtle,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  (int, int) _computeStreaks(List<AlarmHistoryModel> history) {
    final dayOutcomes = <DateTime, bool>{};
    for (final item in history) {
      final d = DateTime(
        item.scheduledTime.year,
        item.scheduledTime.month,
        item.scheduledTime.day,
      );
      if (item.status == AlarmOutcomeStatus.missed) {
        dayOutcomes[d] = false;
      } else if (item.status == AlarmOutcomeStatus.completed && !dayOutcomes.containsKey(d)) {
        dayOutcomes[d] = true;
      }
    }

    final sortedDays = dayOutcomes.keys.toList()..sort();
    var longest = 0;
    var running = 0;
    DateTime? prev;
    for (final day in sortedDays) {
      final ok = dayOutcomes[day] ?? false;
      if (ok) {
        if (prev != null && day.difference(prev).inDays == 1) {
          running++;
        } else {
          running = 1;
        }
        longest = max(longest, running);
        prev = day;
      } else {
        running = 0;
        prev = day;
      }
    }

    var current = 0;
    final descDays = sortedDays.reversed.toList();
    DateTime? expected;
    for (final day in descDays) {
      final ok = dayOutcomes[day] ?? false;
      if (!ok) break;
      if (expected == null) {
        current = 1;
        expected = day.subtract(const Duration(days: 1));
      } else if (day == expected) {
        current++;
        expected = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    return (current, longest);
  }

  List<_DayBarData> _computeLast7Days(List<AlarmHistoryModel> history) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = <_DayBarData>[];

    for (var offset = 6; offset >= 0; offset--) {
      final day = today.subtract(Duration(days: offset));
      final nextDay = day.add(const Duration(days: 1));
      final matches = history.where(
        (h) => !h.scheduledTime.isBefore(day) && h.scheduledTime.isBefore(nextDay),
      );
      final comp = matches.where((h) => h.status == AlarmOutcomeStatus.completed).length;
      final miss = matches.where((h) => h.status == AlarmOutcomeStatus.missed).length;
      result.add(
        _DayBarData(
          label: DateFormat('E').format(day),
          completed: comp,
          missed: miss,
        ),
      );
    }
    return result;
  }
}

class _DayBarData {
  final String label;
  final int completed;
  final int missed;

  const _DayBarData({
    required this.label,
    required this.completed,
    required this.missed,
  });
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return RizeCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: RizeColors.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }
}

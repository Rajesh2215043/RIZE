import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/core/utils/time_formatter.dart';
import 'package:rize/data/models/alarm_history_model.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/shared/widgets/rize_card.dart';
import 'package:rize/shared/widgets/status_badge.dart';

enum _HistoryFilter {
  today('Today'),
  week('This Week'),
  month('This Month'),
  all('All Time');

  final String label;
  const _HistoryFilter(this.label);
}

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;

  List<AlarmHistoryModel> _applyFilter(List<AlarmHistoryModel> all) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);

    return switch (_filter) {
      _HistoryFilter.today =>
        all.where((h) => !h.scheduledTime.isBefore(startOfToday)).toList(),
      _HistoryFilter.week => all
          .where((h) => !h.scheduledTime.isBefore(startOfToday.subtract(const Duration(days: 6))))
          .toList(),
      _HistoryFilter.month => all
          .where((h) => !h.scheduledTime.isBefore(DateTime(now.year, now.month, 1)))
          .toList(),
      _HistoryFilter.all => all,
    };
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(historyProvider);
    final use24Hour = ref.watch(settingsProvider).use24HourFormat;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarm History'),
        actions: [
          IconButton(
            tooltip: 'Clear history',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Clear Alarm History?'),
                  content: const Text('This removes all recorded wake-up logs on this device.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: RizeColors.error),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                await ref.read(historyProvider.notifier).clearAll();
              }
            },
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: _HistoryFilter.values.map((f) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.label),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: historyAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error loading history: $err')),
              data: (all) {
                final items = _applyFilter(all);
                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.history_toggle_off_rounded,
                            size: 56,
                            color: RizeColors.textSecondary,
                          ),
                          const SizedBox(height: 12),
                          Text('No Wake-Up Logs', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 6),
                          const Text(
                            'Completed and missed alarms will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: RizeColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) {
                    final item = items[idx];
                    final statusColor = switch (item.status) {
                      AlarmOutcomeStatus.completed => RizeColors.success,
                      AlarmOutcomeStatus.missed => RizeColors.error,
                      AlarmOutcomeStatus.emergencyStopped => RizeColors.warning,
                    };

                    final scheduled = item.scheduledTime;
                    final dismissed = item.dismissedTime;

                    return RizeCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.alarmLabel,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              StatusBadge(label: item.status.label, color: statusColor),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            DateFormat('EEE, MMM d, y').format(scheduled),
                            style: const TextStyle(color: RizeColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children: [
                              _meta(
                                'Scheduled',
                                TimeFormatter.formatFullTime(
                                  scheduled.hour,
                                  scheduled.minute,
                                  use24Hour: use24Hour,
                                ),
                              ),
                              if (dismissed != null)
                                _meta(
                                  'Dismissed',
                                  TimeFormatter.formatFullTime(
                                    dismissed.hour,
                                    dismissed.minute,
                                    use24Hour: use24Hour,
                                  ),
                                ),
                              _meta('Duration',
                                  TimeFormatter.formatDurationSeconds(item.completionDurationSeconds)),
                              _meta('Snoozes', '${item.snoozeCount}'),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ...item.challengeTypes.map(
                                (t) => StatusBadge(
                                  label: t.title,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              StatusBadge(
                                label: item.difficulty.label,
                                color: RizeColors.textSecondary,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 13),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(color: RizeColors.textSecondary),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

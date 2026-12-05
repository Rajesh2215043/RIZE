import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/app_constants.dart';

class AlarmSnoozeResult {
  final bool enabled;
  final int durationMinutes;
  final int maxSnoozeCount;
  final bool challengeBeforeSnooze;

  const AlarmSnoozeResult({
    required this.enabled,
    required this.durationMinutes,
    required this.maxSnoozeCount,
    required this.challengeBeforeSnooze,
  });
}

class AlarmSnoozeScreen extends StatefulWidget {
  final bool initialEnabled;
  final int initialDurationMinutes;
  final int initialMaxSnoozeCount;
  final bool initialChallengeBeforeSnooze;

  const AlarmSnoozeScreen({
    super.key,
    required this.initialEnabled,
    required this.initialDurationMinutes,
    required this.initialMaxSnoozeCount,
    required this.initialChallengeBeforeSnooze,
  });

  @override
  State<AlarmSnoozeScreen> createState() => _AlarmSnoozeScreenState();
}

class _AlarmSnoozeScreenState extends State<AlarmSnoozeScreen> {
  late bool _enabled;
  late int _duration;
  late int _maxCount;
  late bool _challengeBeforeSnooze;

  @override
  void initState() {
    super.initState();
    _enabled = widget.initialEnabled;
    _duration = AppConstants.snoozeOptionsMinutes.contains(widget.initialDurationMinutes)
        ? widget.initialDurationMinutes
        : 5;
    _maxCount = AppConstants.maxSnoozeCountOptions.contains(widget.initialMaxSnoozeCount)
        ? widget.initialMaxSnoozeCount
        : 2;
    _challengeBeforeSnooze = widget.initialChallengeBeforeSnooze;
  }

  AlarmSnoozeResult get _result => AlarmSnoozeResult(
        enabled: _enabled,
        durationMinutes: _duration,
        maxSnoozeCount: _maxCount,
        challengeBeforeSnooze: _challengeBeforeSnooze,
      );

  void _popWithResult() {
    Navigator.of(context).pop(_result);
  }

  String _formatInterval(int mins) => mins == 1 ? '1 minute' : '$mins minutes';

  String _formatRepeat(int count) {
    if (count >= 99) return 'Forever';
    return count == 1 ? '1 time' : '$count times';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _popWithResult();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popWithResult,
          ),
          title: const Text('Snooze'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Enable snooze',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  Switch(
                    value: _enabled,
                    onChanged: (v) => setState(() => _enabled = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            IgnorePointer(
              ignoring: !_enabled,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 220),
                opacity: _enabled ? 1.0 : 0.42,
                child: Column(
                  children: [
                    _OptionListCard<int>(
                      header: 'Interval',
                      values: AppConstants.snoozeOptionsMinutes,
                      selectedValue: _duration,
                      labelBuilder: _formatInterval,
                      onSelected: (v) => setState(() => _duration = v),
                    ),
                    const SizedBox(height: 16),
                    _OptionListCard<int>(
                      header: 'Repeat',
                      values: AppConstants.maxSnoozeCountOptions,
                      selectedValue: _maxCount,
                      labelBuilder: _formatRepeat,
                      onSelected: (v) => setState(() => _maxCount = v),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Challenge before snooze',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w500,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Require a quick math check before snoozing',
                                  style: TextStyle(
                                    color: RizeColors.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Switch(
                            value: _challengeBeforeSnooze,
                            onChanged: (v) =>
                                setState(() => _challengeBeforeSnooze = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionListCard<T> extends StatelessWidget {
  final String header;
  final List<T> values;
  final T selectedValue;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onSelected;

  const _OptionListCard({
    required this.header,
    required this.values,
    required this.selectedValue,
    required this.labelBuilder,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Text(
              header,
              style: const TextStyle(
                color: RizeColors.textSecondary,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Divider(height: 1, color: scheme.outline.withValues(alpha: 0.6)),
          const SizedBox(height: 4),
          ...values.map((val) {
            final selected = val == selectedValue;
            return InkWell(
              onTap: () => onSelected(val),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                child: Row(
                  children: [
                    Text(
                      labelBuilder(val),
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w400,
                        color: selected ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 12),
                      Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

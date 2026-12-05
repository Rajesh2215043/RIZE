import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/data/models/user_settings_model.dart';

class AlarmVibrationResult {
  final bool enabled;
  final VibrationPattern pattern;

  const AlarmVibrationResult({
    required this.enabled,
    required this.pattern,
  });
}

class AlarmVibrationScreen extends ConsumerStatefulWidget {
  final bool initialEnabled;
  final VibrationPattern initialPattern;

  const AlarmVibrationScreen({
    super.key,
    required this.initialEnabled,
    required this.initialPattern,
  });

  @override
  ConsumerState<AlarmVibrationScreen> createState() =>
      _AlarmVibrationScreenState();
}

class _AlarmVibrationScreenState extends ConsumerState<AlarmVibrationScreen> {
  late bool _enabled;
  late VibrationPattern _pattern;

  @override
  void initState() {
    super.initState();
    _enabled = widget.initialEnabled;
    _pattern = widget.initialPattern;
  }

  AlarmVibrationResult get _result =>
      AlarmVibrationResult(enabled: _enabled, pattern: _pattern);

  void _popWithResult() {
    Navigator.of(context).pop(_result);
  }

  void _selectPattern(VibrationPattern pattern) {
    setState(() {
      _enabled = true;
      _pattern = pattern;
    });
    ref.read(nativeAlarmBridgeProvider).previewVibration(pattern.id);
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
          title: const Text('Vibration'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Enable vibration',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    Switch(
                      value: _enabled,
                      onChanged: (v) {
                        setState(() => _enabled = v);
                        if (v) {
                          ref
                              .read(nativeAlarmBridgeProvider)
                              .previewVibration(_pattern.id);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _enabled ? 1.0 : 0.45,
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(18, 16, 18, 12),
                          child: Text(
                            'Vibrations',
                            style: TextStyle(
                              color: RizeColors.textSecondary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: scheme.outline.withValues(alpha: 0.6),
                        ),
                        Expanded(
                          child: Scrollbar(
                            thumbVisibility: true,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              itemCount: VibrationPattern.values.length,
                              itemBuilder: (context, index) {
                                final item = VibrationPattern.values[index];
                                final selected = _enabled && item == _pattern;
                                return InkWell(
                                  onTap: () => _selectPattern(item),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 15,
                                    ),
                                    child: Row(
                                      children: [
                                        Text(
                                          item.label,
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: selected
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                            color: selected
                                                ? scheme.primary
                                                : scheme.onSurface,
                                          ),
                                        ),
                                        if (selected) ...[
                                          const SizedBox(width: 12),
                                          Icon(
                                            Icons.check_rounded,
                                            size: 19,
                                            color: scheme.primary,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            color: RizeColors.bgSecondary,
            child: Row(
              children: [
                Icon(
                  Icons.vibration_rounded,
                  color: _enabled ? scheme.primary : RizeColors.textSecondary,
                  size: 24,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _enabled
                        ? 'Active pattern: ${_pattern.label}'
                        : 'Vibration is turned off',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: RizeColors.textSecondary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _enabled
                      ? () => ref
                          .read(nativeAlarmBridgeProvider)
                          .previewVibration(_pattern.id)
                      : null,
                  child: const Text('Test'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

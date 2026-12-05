import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/sound_catalog.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/models/user_settings_model.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/features/sounds/sound_library_screen.dart';

class AlarmDefaultsScreen extends ConsumerWidget {
  const AlarmDefaultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final sound = SoundCatalog.findById(settings.defaultSoundId);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Alarm settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          _SettingToggleBlock(
            title: 'Use the built-in speaker',
            caption:
                'Alarms will play through the device speaker even when earphones or Bluetooth audio are connected.',
            value: settings.useBuiltInSpeaker,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(useBuiltInSpeaker: v),
            ),
          ),
          _SettingToggleBlock(
            title: 'Enforce minimum alarm volume',
            caption:
                'Automatically raises the Android alarm stream to your safety floor if hardware volume was turned down.',
            value: settings.enforceVolumeFloor,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(enforceVolumeFloor: v),
            ),
          ),
          if (settings.enforceVolumeFloor)
            _StepperBlock(
              title: 'Minimum volume floor',
              valueLabel: '${settings.minVolumeFloorPercent}%',
              caption:
                  'Guarantees alarms never ring quieter than this level when triggered.',
              onDecrement: settings.minVolumeFloorPercent > 20
                  ? () => notifier.updateSettings(
                        settings.copyWith(
                          minVolumeFloorPercent:
                              settings.minVolumeFloorPercent - 10,
                        ),
                      )
                  : null,
              onIncrement: settings.minVolumeFloorPercent < 100
                  ? () => notifier.updateSettings(
                        settings.copyWith(
                          minVolumeFloorPercent:
                              settings.minVolumeFloorPercent + 10,
                        ),
                      )
                  : null,
            ),
          _SettingToggleBlock(
            title: 'Post-wake "Are you awake?" check',
            caption:
                'Sends an urgent check-in prompt after dismissal; if unconfirmed within 60s, the alarm re-rings at full blast.',
            value: settings.postWakeCheckEnabled,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(postWakeCheckEnabled: v),
            ),
          ),
          if (settings.postWakeCheckEnabled)
            _StepperBlock(
              title: 'Post-wake check delay',
              valueLabel: '${settings.postWakeCheckDelayMinutes} minutes',
              caption:
                  'How long after dismissing an alarm RIZE verifies you did not fall back asleep.',
              onDecrement: settings.postWakeCheckDelayMinutes > 3
                  ? () => notifier.updateSettings(
                        settings.copyWith(
                          postWakeCheckDelayMinutes:
                              settings.postWakeCheckDelayMinutes - 1,
                        ),
                      )
                  : null,
              onIncrement: settings.postWakeCheckDelayMinutes < 5
                  ? () => notifier.updateSettings(
                        settings.copyWith(
                          postWakeCheckDelayMinutes:
                              settings.postWakeCheckDelayMinutes + 1,
                        ),
                      )
                  : null,
            ),
          _SettingToggleBlock(
            title: 'Gradual volume increase',
            caption:
                'Alarms smoothly ramp up volume over 20 seconds instead of starting at full blast.',
            value: settings.defaultGradualVolume,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(defaultGradualVolume: v),
            ),
          ),
          _SettingToggleBlock(
            title: 'Play alarm during challenges',
            caption:
                'Keep playing alarm sound and vibration while solving wake-up challenges. When off, audio pauses until idle timeout.',
            value: settings.playAlarmDuringChallenges,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(playAlarmDuringChallenges: v),
            ),
          ),
          _SettingToggleBlock(
            title: 'Use challenge sound effects',
            caption:
                'Play subtle feedback sounds during challenges, such as when answering correctly or completing stages.',
            value: settings.useChallengeSoundEffects,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(useChallengeSoundEffects: v),
            ),
          ),
          _SettingToggleBlock(
            title: 'Enable vibration by default',
            caption:
                'Newly created alarms turn vibration on automatically using your preferred pattern.',
            value: settings.defaultVibrate,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(defaultVibrate: v),
            ),
          ),
          _SettingToggleBlock(
            title: 'Allow snooze by default',
            caption:
                'When disabled, new alarms start in strict mode with no snooze button.',
            value: settings.defaultSnoozeEnabled,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(defaultSnoozeEnabled: v),
            ),
          ),
          _SettingToggleBlock(
            title: 'Random challenge by default',
            caption:
                'Automatically assigns a randomized wake-up challenge to newly created alarms.',
            value: settings.defaultRandomChallenge,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(defaultRandomChallenge: v),
            ),
          ),
          _StepperBlock(
            title: 'Challenge time limit',
            valueLabel: '${settings.challengeTimeLimitSeconds} seconds',
            caption:
                'Inactivity window while solving challenges before full-volume alarm audio immediately resumes.',
            onDecrement: settings.challengeTimeLimitSeconds > 15
                ? () => notifier.updateSettings(
                      settings.copyWith(
                        challengeTimeLimitSeconds:
                            settings.challengeTimeLimitSeconds - 15,
                      ),
                    )
                : null,
            onIncrement: settings.challengeTimeLimitSeconds < 180
                ? () => notifier.updateSettings(
                      settings.copyWith(
                        challengeTimeLimitSeconds:
                            settings.challengeTimeLimitSeconds + 15,
                      ),
                    )
                : null,
          ),
          _StepperBlock(
            title: 'Default challenge count',
            valueLabel: '${settings.defaultChallengeCount} rounds',
            caption:
                'Default number of questions or rounds assigned to math, memory, and pattern challenges.',
            onDecrement: settings.defaultChallengeCount > 1
                ? () => notifier.updateSettings(
                      settings.copyWith(
                        defaultChallengeCount:
                            settings.defaultChallengeCount - 1,
                      ),
                    )
                : null,
            onIncrement: settings.defaultChallengeCount < 10
                ? () => notifier.updateSettings(
                      settings.copyWith(
                        defaultChallengeCount:
                            settings.defaultChallengeCount + 1,
                      ),
                    )
                : null,
          ),
          const SizedBox(height: 4),
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                _DefaultSelectorRow(
                  title: 'Emergency stop fallback',
                  value: settings.emergencyStopMode.label,
                  onTap: () => _pickEnumSheet<EmergencyStopMode>(
                    context: context,
                    title: 'Emergency stop fallback',
                    items: EmergencyStopMode.values,
                    current: settings.emergencyStopMode,
                    labelBuilder: (m) => m.label,
                    onSelected: (m) => notifier.updateSettings(
                      settings.copyWith(emergencyStopMode: m),
                    ),
                  ),
                ),
                _DefaultSelectorRow(
                  title: 'Default sound',
                  value: sound.name,
                  onTap: () async {
                    final picked =
                        await Navigator.of(context).push<SoundSelectionResult>(
                      MaterialPageRoute(
                        builder: (_) => SoundLibraryScreen(
                          selectionMode: true,
                          initialSoundId: settings.defaultSoundId,
                          initialVolume: settings.defaultVolume,
                          initialGradualVolume: settings.defaultGradualVolume,
                        ),
                      ),
                    );
                    if (picked != null && !picked.sound.isCustom) {
                      await notifier.updateSettings(
                        settings.copyWith(
                          defaultSoundId: picked.sound.id,
                          defaultVolume: picked.soundEnabled
                              ? picked.volume
                              : settings.defaultVolume,
                          defaultGradualVolume: picked.gradualVolume,
                        ),
                      );
                    }
                  },
                ),
                _DefaultSelectorRow(
                  title: 'Default challenge',
                  value: settings.defaultChallengeType.title,
                  onTap: () => _pickEnumSheet<ChallengeType>(
                    context: context,
                    title: 'Default challenge',
                    items: ChallengeType.values,
                    current: settings.defaultChallengeType,
                    labelBuilder: (c) => c.title,
                    onSelected: (c) => notifier.updateSettings(
                      settings.copyWith(defaultChallengeType: c),
                    ),
                  ),
                ),
                _DefaultSelectorRow(
                  title: 'Default difficulty',
                  value: settings.defaultDifficulty.label,
                  onTap: () => _pickEnumSheet<ChallengeDifficulty>(
                    context: context,
                    title: 'Default difficulty',
                    items: ChallengeDifficulty.values,
                    current: settings.defaultDifficulty,
                    labelBuilder: (d) => d.label,
                    onSelected: (d) => notifier.updateSettings(
                      settings.copyWith(defaultDifficulty: d),
                    ),
                  ),
                ),
                _DefaultSelectorRow(
                  title: 'Default vibration',
                  value: settings.defaultVibrationPattern.label,
                  onTap: () => _pickEnumSheet<VibrationPattern>(
                    context: context,
                    title: 'Default vibration',
                    items: VibrationPattern.values,
                    current: settings.defaultVibrationPattern,
                    labelBuilder: (p) => p.label,
                    onSelected: (p) => notifier.updateSettings(
                      settings.copyWith(defaultVibrationPattern: p),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickEnumSheet<T>({
    required BuildContext context,
    required String title,
    required List<T> items,
    required T current,
    required String Function(T) labelBuilder,
    required ValueChanged<T> onSelected,
  }) async {
    final scheme = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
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
              Text(title, style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: items.map((item) {
                    final selected = item == current;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        labelBuilder(item),
                        style: TextStyle(
                          color: selected ? scheme.primary : scheme.onSurface,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      trailing: selected
                          ? Icon(Icons.check_rounded, color: scheme.primary)
                          : null,
                      onTap: () {
                        onSelected(item);
                        Navigator.pop(ctx);
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingToggleBlock extends StatelessWidget {
  final String title;
  final String caption;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingToggleBlock({
    required this.title,
    required this.caption,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                    title,
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Switch(value: value, onChanged: onChanged),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
            child: Text(
              caption,
              style: const TextStyle(
                color: RizeColors.textSecondary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperBlock extends StatelessWidget {
  final String title;
  final String valueLabel;
  final String caption;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  const _StepperBlock({
    required this.title,
    required this.valueLabel,
    required this.caption,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                    title,
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onDecrement,
                  icon: const Icon(Icons.remove_rounded, size: 20),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    valueLabel,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onIncrement,
                  icon: const Icon(Icons.add_rounded, size: 20),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
            child: Text(
              caption,
              style: const TextStyle(
                color: RizeColors.textSecondary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DefaultSelectorRow extends StatelessWidget {
  final String title;
  final String value;
  final VoidCallback onTap;

  const _DefaultSelectorRow({
    required this.title,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: RizeColors.textSecondary,
                  fontSize: 14,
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
    );
  }
}

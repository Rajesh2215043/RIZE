import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rize/app/router.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/app_constants.dart';
import 'package:rize/core/constants/sound_catalog.dart';
import 'package:rize/core/errors/app_exception.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/core/services/backup_service.dart';
import 'package:rize/data/models/alarm_model.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/models/user_settings_model.dart';
import 'package:rize/data/repositories/settings_repository.dart';
import 'package:rize/features/alarms/alarm_ringing_screen.dart';
import 'package:rize/features/challenges/challenge_selection_screen.dart';
import 'package:rize/features/challenges/qr/qr_manager_screen.dart';
import 'package:rize/features/permissions/permissions_screen.dart';
import 'package:rize/features/settings/about_screen.dart';
import 'package:rize/features/settings/alarm_defaults_screen.dart';
import 'package:rize/features/settings/bedtime_routine_screen.dart';
import 'package:rize/features/settings/wake_guard_screen.dart';
import 'package:rize/features/sounds/sound_library_screen.dart';
import 'package:rize/shared/widgets/how_rize_works_sheet.dart';
import 'package:uuid/uuid.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _showThemeSheet(BuildContext context, WidgetRef ref) async {
    final scheme = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer(
          builder: (ctx, modalRef, _) {
            final settings = modalRef.watch(settingsProvider);
            final notifier = modalRef.read(settingsProvider.notifier);
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: scheme.outline,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Appearance',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<AppThemePreference>(
                        segments: AppThemePreference.values
                            .map(
                              (t) => ButtonSegment(
                                value: t,
                                label: Text(t.label),
                              ),
                            )
                            .toList(),
                        selected: {settings.themePreference},
                        onSelectionChanged: (s) => notifier.updateSettings(
                          settings.copyWith(themePreference: s.first),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Accent Color',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: AccentColorOption.values.map((opt) {
                        final selected = opt == settings.accentColor;
                        return GestureDetector(
                          onTap: () => notifier.updateSettings(
                            settings.copyWith(accentColor: opt),
                          ),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: opt.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? scheme.onSurface
                                    : scheme.outline,
                                width: selected ? 2.5 : 1,
                              ),
                            ),
                            child: selected
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: Colors.black,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    try {
      final jsonStr = await BackupService.buildBackupJson(ref);
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final fileName = 'rize_backup_$stamp.json';
      final bytes = utf8.encode(jsonStr);

      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Export RIZE Backup',
        fileName: fileName,
        mimeType: 'application/json',
        bytes: bytes,
      );

      if (savedUri != null) {
        if (savedUri.scheme == 'file') {
          final f = File(savedUri.toFilePath());
          if (!await f.exists() || await f.length() == 0) {
            await f.writeAsBytes(bytes, flush: true);
          }
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Backup exported: $fileName')),
          );
        }
      } else {
        // Fallback so users can still export on devices where SAF is dismissed/unavailable.
        final docs = await getApplicationDocumentsDirectory();
        final fallbackPath = p.join(docs.path, fileName);
        await File(fallbackPath).writeAsBytes(bytes, flush: true);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Backup saved in app storage: $fileName')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: RizeColors.error,
          ),
        );
      }
    }
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Select RIZE Backup JSON',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final content = utf8.decode(bytes);
      if (content.trim().isEmpty) {
        throw const AppException('Selected backup file is empty.');
      }

      if (!context.mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Restore Backup?'),
          content: const Text(
            'This will import alarms, QR codes, history, and settings from the selected backup file and reschedule enabled alarms.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirm != true) return;

      final summary = await BackupService.restoreFromJsonString(content, ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Restored ${summary.alarmsRestored} alarms, '
              '${summary.qrCodesRestored} QR codes, and '
              '${summary.historyRestored} history logs.',
            ),
          ),
        );
      }
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: RizeColors.error),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Restore failed: $e'),
            backgroundColor: RizeColors.error,
          ),
        );
      }
    }
  }

  Future<void> _runTestAlarm(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final now = DateTime.now();
    final test = AlarmModel(
      id: const Uuid().v4(),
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
    );
    try {
      await ref.read(alarmsProvider.notifier).triggerTestAlarm(test);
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final perms = ref.watch(permissionProvider);
    final sound = SoundCatalog.findById(settings.defaultSoundId);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 6, 20, 18),
            child: _RizeSettingsHeroBanner(),
          ),
          _sectionHeader('App'),
          _SettingsRow(
            leading: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              child: Text(
                '24',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            title: '24-hour format',
            trailingText: settings.use24HourFormat ? 'On' : 'Off',
            onTap: () => notifier.updateSettings(
              settings.copyWith(use24HourFormat: !settings.use24HourFormat),
            ),
          ),
          _SettingsRow(
            icon: Icons.palette_outlined,
            title: 'Theme & accent',
            trailingText: settings.themePreference.label,
            onTap: () => _showThemeSheet(context, ref),
          ),
          _SettingsRow(
            icon: Icons.verified_user_outlined,
            title: 'Permission settings',
            trailingText: perms.hasAnyAttentionNeeded ? 'Check' : 'Ready',
            trailingColor: perms.hasAnyAttentionNeeded
                ? RizeColors.warning
                : RizeColors.success,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PermissionsScreen()),
            ),
          ),
          _SettingsRow(
            icon: Icons.notifications_none_rounded,
            title: 'Alarm settings',
            trailingText:
                '${settings.defaultChallengeType.title} · ${settings.defaultDifficulty.label}',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AlarmDefaultsScreen()),
            ),
          ),
          _SettingsRow(
            icon: Icons.security_rounded,
            title: 'Wake-up guard',
            trailingText: perms.overlay.isSatisfied ? 'On' : 'Check',
            trailingColor: perms.overlay.isSatisfied
                ? RizeColors.success
                : RizeColors.warning,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const WakeGuardScreen()),
            ),
          ),
          _SettingsRow(
            icon: Icons.music_note_outlined,
            title: 'Sound library',
            trailingText: sound.name,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SoundLibraryScreen()),
            ),
          ),
          _SettingsRow(
            icon: Icons.extension_outlined,
            title: 'Challenge lab',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ChallengeSelectionScreen(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _sectionHeader('Routine & Tools'),
          _SettingsRow(
            icon: Icons.qr_code_2_rounded,
            title: 'Registered QR codes',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const QrManagerScreen()),
            ),
          ),
          _SettingsRow(
            icon: Icons.nights_stay_outlined,
            title: 'Bedtime routine',
            trailingText: settings.bedtimeReminderEnabled ? 'Active' : 'Off',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BedtimeRoutineScreen()),
            ),
          ),
          _SettingsRow(
            icon: Icons.play_circle_outline_rounded,
            title: 'Run test alarm',
            onTap: () => _runTestAlarm(context, ref),
          ),
          const SizedBox(height: 14),
          _sectionHeader('Backup & Data'),
          _SettingsRow(
            icon: Icons.file_upload_outlined,
            title: 'Export backup (JSON)',
            onTap: () => _exportBackup(context, ref),
          ),
          _SettingsRow(
            icon: Icons.file_download_outlined,
            title: 'Restore from backup',
            onTap: () => _importBackup(context, ref),
          ),
          const SizedBox(height: 14),
          _sectionHeader('About'),
          _SettingsRow(
            icon: Icons.help_outline_rounded,
            title: 'How RIZE works',
            onTap: () => showHowRizeWorksSheet(context),
          ),
          _SettingsRow(
            icon: Icons.info_outline_rounded,
            title: 'About RIZE',
            trailingText: 'v${AppConstants.appVersion}',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
      child: Text(
        text,
        style: const TextStyle(
          color: RizeColors.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData? icon;
  final Widget? leading;
  final String title;
  final String? trailingText;
  final Color? trailingColor;
  final VoidCallback onTap;

  const _SettingsRow({
    this.icon,
    this.leading,
    required this.title,
    this.trailingText,
    this.trailingColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        child: Row(
          children: [
            leading ??
                Icon(
                  icon,
                  size: 22,
                  color: scheme.onSurface.withValues(alpha: 0.9),
                ),
            const SizedBox(width: 16),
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
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 165),
                  child: Text(
                    trailingText!,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: trailingColor ?? RizeColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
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

class _RizeSettingsHeroBanner extends StatelessWidget {
  const _RizeSettingsHeroBanner();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 134,
        width: double.infinity,
        color: const Color(0xFFFFD600),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _HeroShapesPainter()),
            ),
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'RIZE',
                    style: TextStyle(
                      color: Color(0xFF111113),
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3.5,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    AppConstants.tagline,
                    style: TextStyle(
                      color: Color(0xFF27272A),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroShapesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final green = Paint()..color = const Color(0xFF22C55E);
    final blue = Paint()..color = const Color(0xFF2563EB);
    final pink = Paint()..color = const Color(0xFFF4A5AE);
    final red = Paint()..color = const Color(0xFFDC2626);

    canvas.save();
    canvas.translate(size.width * 0.17, -14);
    canvas.rotate(0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 56, 38),
        const Radius.circular(8),
      ),
      green,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(size.width * 0.08, size.height - 42);
    canvas.rotate(0.14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 52, 34),
        const Radius.circular(11),
      ),
      pink,
    );
    canvas.restore();

    final cx = size.width * 0.84;
    final cy = size.height * 0.34;
    final pentagon = Path();
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / 5) + 0.15;
      final px = cx + 22 * math.cos(angle);
      final py = cy + 22 * math.sin(angle);
      if (i == 0) {
        pentagon.moveTo(px, py);
      } else {
        pentagon.lineTo(px, py);
      }
    }
    pentagon.close();
    canvas.drawPath(pentagon, blue);

    final sx = size.width * 0.72;
    final sy = size.height * 0.90;
    final burst = Path();
    const spikes = 14;
    for (var i = 0; i < spikes * 2; i++) {
      final r = i.isEven ? 28.0 : 17.0;
      final a = i * math.pi / spikes;
      final px = sx + r * math.cos(a);
      final py = sy + r * math.sin(a);
      if (i == 0) {
        burst.moveTo(px, py);
      } else {
        burst.lineTo(px, py);
      }
    }
    burst.close();
    canvas.drawPath(burst, red);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

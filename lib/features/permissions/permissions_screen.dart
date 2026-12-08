import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/permissions/permission_models.dart';
import 'package:rize/core/permissions/permission_service.dart';

class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key});

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => ref.read(permissionProvider.notifier).refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(permissionProvider.notifier).refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(permissionProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Permission settings'),
        actions: [
          IconButton(
            tooltip: 'Recheck',
            onPressed: () => ref.read(permissionProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
            child: Text(
              'Why RIZE requests each permission',
              style: TextStyle(
                fontSize: 20.5,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: scheme.onSurface,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 0, 4, 18),
            child: Text(
              'RIZE works 100% offline. Every permission below is used strictly on your device to guarantee alarms wake you on time and cannot be bypassed.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: RizeColors.textSecondary,
              ),
            ),
          ),
          _PermissionCardRow(
            title: 'Notifications Permission',
            whyNeeded:
                'Needed to run the active alarm service, display live challenge controls, and send your post-wake "Are you awake?" check-in.',
            status: snap.notifications,
            tierLabel: 'Required',
            isOptional: false,
            onTap: () async {
              if (!snap.notifications.isSatisfied) {
                await ref
                    .read(permissionProvider.notifier)
                    .requestNotifications();
              } else {
                await ref
                    .read(permissionProvider.notifier)
                    .openSettings(RizePermissionType.notifications);
              }
            },
          ),
          _PermissionCardRow(
            title: 'Exact Alarm Permission',
            whyNeeded:
                'Needed so Android fires your alarm at the exact minute instead of batching or delaying it during overnight Doze mode.',
            status: snap.exactAlarm,
            tierLabel: 'Required',
            isOptional: false,
            onTap: () => ref
                .read(permissionProvider.notifier)
                .openSettings(RizePermissionType.exactAlarm),
          ),
          _PermissionCardRow(
            title: 'Full-Screen Alarm Access',
            whyNeeded:
                'Needed to open the ringing screen and wake-up mission automatically on top of your lock screen as soon as an alarm triggers.',
            status: snap.fullScreenIntent,
            tierLabel: 'Required',
            isOptional: false,
            onTap: () => ref
                .read(permissionProvider.notifier)
                .openSettings(RizePermissionType.fullScreenIntent),
          ),
          _PermissionCardRow(
            title: 'Display Over Other Apps Permission',
            whyNeeded:
                'Needed by Wake-Up Guard so RIZE can immediately reopen the challenge screen if you tap Home or Recents before dismissing.',
            status: snap.overlay,
            tierLabel: 'Recommended',
            isOptional: true,
            onTap: () => ref
                .read(permissionProvider.notifier)
                .openSettings(RizePermissionType.overlay),
          ),
          _PermissionCardRow(
            title: 'Background Battery Permission',
            whyNeeded:
                'Needed to stop Android battery optimization from killing alarm audio, countdown timers, or background rescheduling after reboot.',
            status: snap.batteryOptimization,
            tierLabel: 'Recommended',
            isOptional: true,
            onTap: () => ref
                .read(permissionProvider.notifier)
                .openSettings(RizePermissionType.batteryOptimization),
          ),
          _PermissionCardRow(
            title: 'Camera Access (QR Challenge)',
            whyNeeded:
                'Needed only when you select a QR/Barcode challenge to verify you walked away from bed. Scans happen locally; nothing is saved or uploaded.',
            status: snap.camera,
            tierLabel: 'Optional',
            isOptional: true,
            onTap: () async {
              if (!snap.camera.isSatisfied) {
                await ref.read(permissionProvider.notifier).requestCamera();
              } else {
                await ref
                    .read(permissionProvider.notifier)
                    .openSettings(RizePermissionType.camera);
              }
            },
          ),
          if (snap.manufacturerGuidance.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.phone_android_rounded,
                    size: 19,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${snap.manufacturer} device tip',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          snap.manufacturerGuidance,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: RizeColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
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
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Close',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionCardRow extends StatelessWidget {
  final String title;
  final String whyNeeded;
  final PermissionStatusState status;
  final String tierLabel;
  final bool isOptional;
  final VoidCallback onTap;

  const _PermissionCardRow({
    required this.title,
    required this.whyNeeded,
    required this.status,
    required this.tierLabel,
    required this.isOptional,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final satisfied = status.isSatisfied;
    final badgeColor = satisfied
        ? const Color(0xFF22C55E)
        : (isOptional ? RizeColors.warning : RizeColors.error);
    final pillText = satisfied ? 'Granted' : tierLabel;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      satisfied
                          ? Icons.check_rounded
                          : Icons.priority_high_rounded,
                      color: satisfied ? Colors.white : Colors.black,
                      size: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              softWrap: true,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              pillText,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: satisfied ? RizeColors.success : badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        whyNeeded,
                        style: const TextStyle(
                          fontSize: 12.8,
                          height: 1.42,
                          color: RizeColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: RizeColors.textSecondary,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

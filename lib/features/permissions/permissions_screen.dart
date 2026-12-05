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
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 20),
            child: Text(
              'RIZE needs the permissions below to ring reliably',
              style: TextStyle(
                fontSize: 20.5,
                fontWeight: FontWeight.w500,
                height: 1.35,
                color: scheme.onSurface,
              ),
            ),
          ),
          _PermissionCardRow(
            title: 'Notifications Permission',
            status: snap.notifications,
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
            status: snap.exactAlarm,
            isOptional: false,
            onTap: () => ref
                .read(permissionProvider.notifier)
                .openSettings(RizePermissionType.exactAlarm),
          ),
          _PermissionCardRow(
            title: 'Full-Screen Alarm Access',
            status: snap.fullScreenIntent,
            isOptional: false,
            onTap: () => ref
                .read(permissionProvider.notifier)
                .openSettings(RizePermissionType.fullScreenIntent),
          ),
          _PermissionCardRow(
            title: 'Display Over Other Apps Permission',
            status: snap.overlay,
            isOptional: true,
            onTap: () => ref
                .read(permissionProvider.notifier)
                .openSettings(RizePermissionType.overlay),
          ),
          _PermissionCardRow(
            title: 'Background Battery Permission',
            status: snap.batteryOptimization,
            isOptional: true,
            onTap: () => ref
                .read(permissionProvider.notifier)
                .openSettings(RizePermissionType.batteryOptimization),
          ),
          _PermissionCardRow(
            title: 'Camera Access (QR Challenge)',
            status: snap.camera,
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
  final PermissionStatusState status;
  final bool isOptional;
  final VoidCallback onTap;

  const _PermissionCardRow({
    required this.title,
    required this.status,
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    satisfied ? Icons.check_rounded : Icons.priority_high_rounded,
                    color: satisfied ? Colors.white : Colors.black,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 14),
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
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: RizeColors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

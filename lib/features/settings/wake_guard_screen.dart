import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/permissions/permission_models.dart';
import 'package:rize/core/permissions/permission_service.dart';

class WakeGuardScreen extends ConsumerStatefulWidget {
  const WakeGuardScreen({super.key});

  @override
  ConsumerState<WakeGuardScreen> createState() => _WakeGuardScreenState();
}

class _WakeGuardScreenState extends ConsumerState<WakeGuardScreen>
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
    final guardFullyReady =
        snap.overlay.isSatisfied && snap.batteryOptimization.isSatisfied;

    return Scaffold(
      appBar: AppBar(title: const Text('Wake-up guard')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Anti-escape ring lock',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: (guardFullyReady
                                  ? RizeColors.success
                                  : RizeColors.warning)
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          guardFullyReady ? 'Active' : 'Partial',
                          style: TextStyle(
                            color: guardFullyReady
                                ? RizeColors.success
                                : RizeColors.warning,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(6, 10, 6, 26),
                  child: Text(
                    'Locks the Back button and automatically re-opens RIZE if you press Home or Recents while an alarm is ringing until you solve the challenge.',
                    style: TextStyle(
                      color: RizeColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                  child: Text(
                    'Required permissions',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                _GuardPermissionCard(
                  title: 'Display Over Other Apps Permission',
                  whyNeeded:
                      'Allows RIZE to bring back the active challenge screen immediately if you press Home or Recents before solving it.',
                  status: snap.overlay,
                  onTap: () => ref
                      .read(permissionProvider.notifier)
                      .openSettings(RizePermissionType.overlay),
                ),
                _GuardPermissionCard(
                  title: 'Background Battery Permission',
                  whyNeeded:
                      'Keeps the alarm service and guard watcher alive in the background without Android suspending RIZE overnight.',
                  status: snap.batteryOptimization,
                  onTap: () => ref
                      .read(permissionProvider.notifier)
                      .openSettings(RizePermissionType.batteryOptimization),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Text(
                'Home and Recents auto-relaunch depends on Display Over Other Apps and Background Battery permissions. Behavior may vary slightly by device manufacturer and Android version.',
                style: const TextStyle(
                  color: RizeColors.textSecondary,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuardPermissionCard extends StatelessWidget {
  final String title;
  final String whyNeeded;
  final PermissionStatusState status;
  final VoidCallback onTap;

  const _GuardPermissionCard({
    required this.title,
    required this.whyNeeded,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final satisfied = status.isSatisfied;
    final badgeColor =
        satisfied ? const Color(0xFF22C55E) : RizeColors.warning;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
                      Text(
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
                      const SizedBox(height: 5),
                      Text(
                        whyNeeded,
                        style: const TextStyle(
                          fontSize: 12.6,
                          height: 1.4,
                          color: RizeColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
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

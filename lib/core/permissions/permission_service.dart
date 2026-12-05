import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/core/permissions/permission_models.dart';
import 'package:rize/core/services/native_alarm_bridge.dart';

final nativeAlarmBridgeProvider = Provider<NativeAlarmBridge>((ref) {
  return NativeAlarmBridge();
});

final permissionProvider =
    NotifierProvider<PermissionNotifier, RizePermissionSnapshot>(PermissionNotifier.new);

class PermissionNotifier extends Notifier<RizePermissionSnapshot> {
  @override
  RizePermissionSnapshot build() {
    Future.microtask(refresh);
    return const RizePermissionSnapshot();
  }

  Future<RizePermissionSnapshot> refresh() async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    final snapshot = await bridge.checkAllPermissions();
    state = snapshot;
    return snapshot;
  }

  Future<void> requestNotifications() async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    await bridge.requestNotificationPermission();
    await refresh();
  }

  Future<bool> requestCamera() async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    final granted = await bridge.requestCameraPermission();
    await refresh();
    return granted;
  }

  Future<void> openSettings(RizePermissionType type) async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    await bridge.openPermissionSettings(type);
  }
}

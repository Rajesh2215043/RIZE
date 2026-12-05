enum PermissionStatusState {
  enabled('Enabled'),
  notEnabled('Not enabled'),
  restricted('Restricted'),
  notRequired('Not required'),
  checking('Checking');

  final String label;
  const PermissionStatusState(this.label);

  bool get isSatisfied =>
      this == PermissionStatusState.enabled || this == PermissionStatusState.notRequired;

  static PermissionStatusState fromId(String? id) {
    return switch (id) {
      'enabled' => PermissionStatusState.enabled,
      'notEnabled' => PermissionStatusState.notEnabled,
      'restricted' => PermissionStatusState.restricted,
      'notRequired' => PermissionStatusState.notRequired,
      _ => PermissionStatusState.checking,
    };
  }
}

enum RizePermissionType {
  overlay,
  fullScreenIntent,
  exactAlarm,
  notifications,
  batteryOptimization,
  vibration,
  camera,
  backgroundOperation,
}

class RizePermissionSnapshot {
  final PermissionStatusState overlay;
  final PermissionStatusState fullScreenIntent;
  final PermissionStatusState exactAlarm;
  final PermissionStatusState notifications;
  final PermissionStatusState batteryOptimization;
  final PermissionStatusState vibration;
  final PermissionStatusState camera;
  final PermissionStatusState backgroundOperation;
  final String manufacturer;
  final String model;
  final int sdkInt;
  final String manufacturerGuidance;

  const RizePermissionSnapshot({
    this.overlay = PermissionStatusState.checking,
    this.fullScreenIntent = PermissionStatusState.checking,
    this.exactAlarm = PermissionStatusState.checking,
    this.notifications = PermissionStatusState.checking,
    this.batteryOptimization = PermissionStatusState.checking,
    this.vibration = PermissionStatusState.checking,
    this.camera = PermissionStatusState.checking,
    this.backgroundOperation = PermissionStatusState.checking,
    this.manufacturer = 'Android',
    this.model = '',
    this.sdkInt = 34,
    this.manufacturerGuidance = '',
  });

  bool get isCoreAlarmReady => notifications.isSatisfied && exactAlarm.isSatisfied;

  bool get hasAnyAttentionNeeded =>
      !notifications.isSatisfied ||
      !exactAlarm.isSatisfied ||
      !fullScreenIntent.isSatisfied;

  PermissionStatusState statusFor(RizePermissionType type) {
    return switch (type) {
      RizePermissionType.overlay => overlay,
      RizePermissionType.fullScreenIntent => fullScreenIntent,
      RizePermissionType.exactAlarm => exactAlarm,
      RizePermissionType.notifications => notifications,
      RizePermissionType.batteryOptimization => batteryOptimization,
      RizePermissionType.vibration => vibration,
      RizePermissionType.camera => camera,
      RizePermissionType.backgroundOperation => backgroundOperation,
    };
  }
}

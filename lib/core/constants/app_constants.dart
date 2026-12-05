class AppConstants {
  AppConstants._();

  static const String appName = 'RIZE';
  static const String tagline = 'Wake up. Level up.';
  static const String brandFooter = "Don't snooze your potential.";
  static const String appVersion = '1.0.0';
  static const int buildNumber = 1;

  static const String methodChannelName = 'com.rize.alarm.rize/alarm_engine';
  static const String eventChannelName = 'com.rize.alarm.rize/alarm_events';

  static const List<int> snoozeOptionsMinutes = [1, 3, 5, 10, 15, 30];
  static const List<int> maxSnoozeCountOptions = [99, 1, 2, 3, 5, 10];

  static const String privacyPolicySummary =
      'RIZE operates 100% offline on your device. All alarms, challenge sessions, '
      'wake-up history, statistics, and registered QR codes are stored locally on '
      'your phone. No personal data is collected, transmitted, or shared with any '
      'external server. Camera permission is used exclusively on-device when you '
      'configure or solve a QR Code wake-up challenge.';
}

// ============================================================
// ThermoWatch - Application Constants
// ============================================================

class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'ThermoWatch';
  static const String appTagline = 'Continuous Temperature Monitoring';
  static const String appVersion = '1.0.0';

  // Firestore Collections
  static const String usersCollection = 'users';
  static const String temperatureRecordsCollection = 'temperature_records';
  static const String notificationsCollection = 'notifications';
  static const String devicesCollection = 'devices';
  static const String settingsCollection = 'settings';

  // SharedPreferences Keys
  static const String keyTermsAccepted = 'terms_accepted';
  static const String keyThemeMode = 'theme_mode';
  static const String keyLanguage = 'language';
  static const String keyBackgroundMonitoring = 'background_monitoring';
  static const String keyNotificationsEnabled = 'notifications_enabled';
  static const String keyRememberSession = 'remember_session';

  // BLE Constants — must match the ESP32 firmware exactly.
  static const String esp32ServiceUuid = '12345678-1234-1234-1234-123456789abc';
  static const String temperatureCharUuid =
      'abcdefab-1234-5678-1234-abcdefabcdef';
  static const String commandCharUuid = 'fedcba98-7654-3210-fedc-ba9876543210';
  static const int bleScanDurationSeconds = 10;
  static const int bleReconnectDelaySeconds = 5;
  static const int bleMaxReconnectAttempts = 5;

  // Temperature Classification Thresholds
  static const double hypothermiaThreshold = 35.0;
  static const double normalMaxThreshold = 37.5;
  static const double minValidTemperature = 20.0;
  static const double maxValidTemperature = 50.0;

  // Notification Channels
  static const String monitoringChannelId = 'thermowatch_monitoring';
  static const String alertChannelId = 'thermowatch_alerts';
  static const String monitoringChannelName = 'Temperature Monitoring';
  static const String alertChannelName = 'Health Alerts';

  // Foreground Service
  static const int foregroundServiceNotificationId = 1001;

  // WorkManager Task Names
  static const String backgroundSyncTask = 'thermowatch_background_sync';
  static const String temperatureUploadTask = 'thermowatch_temperature_upload';

  // Splash Duration
  static const int splashDurationSeconds = 3;

  // Pagination
  static const int defaultPageSize = 20;

  // Chart periods
  static const String chartDaily = 'daily';
  static const String chartWeekly = 'weekly';
  static const String chartMonthly = 'monthly';
}

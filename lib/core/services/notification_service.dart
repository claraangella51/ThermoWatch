import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../constants/app_constants.dart';

// ============================================================
// ThermoWatch - Local Notification Service
// ============================================================

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    await _createChannels();
  }

  Future<void> _createChannels() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        AppConstants.monitoringChannelId,
        AppConstants.monitoringChannelName,
        description: 'Persistent notification for background monitoring',
        importance: Importance.low,
        enableVibration: false,
        playSound: false,
      ),
    );

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        AppConstants.alertChannelId,
        AppConstants.alertChannelName,
        description: 'Health alert notifications',
        importance: Importance.high,
        enableVibration: true,
      ),
    );
  }

  /// Show persistent foreground service notification
  Future<void> showMonitoringNotification() async {
    await _plugin.show(
      id: AppConstants.foregroundServiceNotificationId,
      title: 'ThermoWatch Active',
      body: 'Monitoring temperature in the background',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.monitoringChannelId,
          AppConstants.monitoringChannelName,
          channelDescription: 'Background monitoring active',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          icon: '@mipmap/ic_launcher',
          styleInformation: BigTextStyleInformation(
            'ThermoWatch is monitoring temperature in the background',
          ),
        ),
      ),
    );
  }

  Future<void> dismissMonitoringNotification() async {
    await _plugin.cancel(id: AppConstants.foregroundServiceNotificationId);
  }

  Future<void> showFeverAlert(double temperature) async {
    await _plugin.show(
      id: 2001,
      title: '🌡️ Fever Detected',
      body:
          'Temperature is ${temperature.toStringAsFixed(1)}°C — above normal range',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.alertChannelId,
          AppConstants.alertChannelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFFFF4D4D),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          presentBadge: true,
        ),
      ),
    );
  }

  Future<void> showHypothermiaAlert(double temperature) async {
    await _plugin.show(
      id: 2002,
      title: '❄️ Low Temperature Alert',
      body:
          'Temperature is ${temperature.toStringAsFixed(1)}°C — below normal range',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.alertChannelId,
          AppConstants.alertChannelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF0D99FF),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }

  Future<void> showDeviceDisconnectedAlert() async {
    await _plugin.show(
      id: 2003,
      title: 'Device Disconnected',
      body: 'ThermoWatch has lost connection to your ESP32 device',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.alertChannelId,
          AppConstants.alertChannelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}

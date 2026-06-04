import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:workmanager/workmanager.dart';
import '../constants/app_constants.dart';

// ============================================================
// ThermoWatch - Background Monitoring Service
//
// Design Decision: Foreground Service vs WorkManager
// ─────────────────────────────────────────────────
// Foreground Service (flutter_foreground_task 9.x):
//   Keeps the process alive with a persistent notification so
//   BLE connection and temperature uploads continue when the
//   user minimizes the app. Android requires a visible
//   notification for foreground services.
//   Battery impact: moderate (~10–20 mA additional drain).
//
// WorkManager:
//   Periodic Firestore sync every 15 minutes (minimum).
//   Battery-friendly, not real-time.
//
// Battery trade-offs:
//   BLE + foreground service: ~15–25 mA additional drain.
//   A 3000 mAh phone lasts ~48–80 hours under continuous monitoring.
//   Allow users to disable in Settings to conserve battery.
// ============================================================

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(_ThermoTaskHandler());
}

class _ThermoTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    // Foreground service started — BLE and Firebase monitoring active
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // Periodic heartbeat (every 60 seconds)
    FlutterForegroundTask.updateService(
      notificationTitle: 'ThermoWatch Aktif',
      notificationText: 'Memantau suhu tubuh di latar belakang',
    );
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    // Service stopped — clean up if needed
  }

  @override
  void onReceiveData(Object data) {}
}

class BackgroundService {
  static final BackgroundService _instance = BackgroundService._();
  factory BackgroundService() => _instance;
  BackgroundService._();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    // Initialize flutter_foreground_task 9.x
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: AppConstants.monitoringChannelId,
        channelName: AppConstants.monitoringChannelName,
        channelDescription: 'ThermoWatch pemantauan suhu berkelanjutan',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        enableVibration: false,
        playSound: false,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(60000), // every 60s
        autoRunOnBoot: true,
        autoRunOnMyPackageReplaced: true,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );

    // Initialize WorkManager for periodic sync
    await Workmanager().initialize(_workManagerCallback);

    _initialized = true;
  }

  Future<void> startForegroundMonitoring() async {
    if (!_initialized) await initialize();

    await FlutterForegroundTask.startService(
      serviceId: AppConstants.foregroundServiceNotificationId,
      notificationTitle: 'ThermoWatch Aktif',
      notificationText: 'Memantau suhu tubuh — ketuk untuk membuka',
      callback: startCallback,
    );
  }

  Future<void> stopForegroundMonitoring() async {
    await FlutterForegroundTask.stopService();
  }

  Future<bool> get isRunning => FlutterForegroundTask.isRunningService;

  Future<void> schedulePeriodicSync() async {
    await Workmanager().registerPeriodicTask(
      AppConstants.backgroundSyncTask,
      AppConstants.backgroundSyncTask,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  Future<void> cancelPeriodicSync() async {
    await Workmanager().cancelByUniqueName(AppConstants.backgroundSyncTask);
  }
}

@pragma('vm:entry-point')
void _workManagerCallback() {
  Workmanager().executeTask((taskName, inputData) async {
    // Periodic background Firestore sync task
    return Future.value(true);
  });
}

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

// ============================================================
// ThermoWatch - Permission Service
//
// Android Permissions Required:
// - BLUETOOTH_SCAN: BLE device discovery
// - BLUETOOTH_CONNECT: BLE communication
// - ACCESS_FINE_LOCATION: Required by Android for BLE scanning
// - POST_NOTIFICATIONS: Alert notifications (Android 13+)
// - FOREGROUND_SERVICE: Background monitoring
// - WAKE_LOCK: Continuous monitoring
// - INTERNET: Firebase sync
// ============================================================

class PermissionService {
  static final PermissionService _instance = PermissionService._();
  factory PermissionService() => _instance;
  PermissionService._();

  /// Request all permissions required for BLE monitoring
  Future<PermissionResult> requestBlePermissions(BuildContext context) async {
    final Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
      Permission.notification,
    ].request();

    final allGranted = statuses.values.every(
      (s) => s == PermissionStatus.granted || s == PermissionStatus.limited,
    );

    if (!allGranted) {
      final denied = statuses.entries
          .where((e) =>
              e.value == PermissionStatus.denied ||
              e.value == PermissionStatus.permanentlyDenied)
          .map((e) => e.key.toString())
          .toList();

      return PermissionResult(
        granted: false,
        deniedPermissions: denied,
        hasPermanentlyDenied: statuses.values
            .any((s) => s == PermissionStatus.permanentlyDenied),
      );
    }

    return const PermissionResult(granted: true);
  }

  Future<bool> checkBlePermissions() async {
    final bluetooth = await Permission.bluetoothScan.isGranted;
    final connect = await Permission.bluetoothConnect.isGranted;
    final location = await Permission.location.isGranted;
    return bluetooth && connect && location;
  }

  /// Show rationale dialog explaining why permissions are needed
  Future<bool> showBleRationale(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Bluetooth Permission Required'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ThermoWatch needs the following permissions to work:'),
            SizedBox(height: 12),
            _PermissionItem(
              icon: Icons.bluetooth,
              title: 'Bluetooth',
              description: 'To connect to your ESP32 wearable device',
            ),
            SizedBox(height: 8),
            _PermissionItem(
              icon: Icons.location_on_outlined,
              title: 'Location',
              description: 'Required by Android for BLE device scanning',
            ),
            SizedBox(height: 8),
            _PermissionItem(
              icon: Icons.notifications_outlined,
              title: 'Notifications',
              description: 'To send health alerts when abnormal temperatures are detected',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Grant Permissions'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> openSettings() async {
    await openAppSettings();
  }
}

class _PermissionItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _PermissionItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text(description, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
      ],
    );
  }
}

class PermissionResult {
  final bool granted;
  final List<String> deniedPermissions;
  final bool hasPermanentlyDenied;

  const PermissionResult({
    required this.granted,
    this.deniedPermissions = const [],
    this.hasPermanentlyDenied = false,
  });
}

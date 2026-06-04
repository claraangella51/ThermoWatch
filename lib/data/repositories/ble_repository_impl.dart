import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/ble_device_entity.dart';
import '../../domain/repositories/ble_repository.dart';

// ============================================================
// BLE Repository Implementation — ThermoWatch
//
// Supported data formats from ESP32:
//   1. JSON:          {"temperature": 36.7}
//   2. JSON extended: {"temperature": 36.7, "timestamp": 123}
//   3. Plain string:  "36.7" or "36.70\r\n"
//   4. Raw float:     4 bytes IEEE-754 little-endian
//   5. Fixed-point:   2 bytes (value × 100)
//   6. Single byte:   integer degrees
//
// Connection strategy:
//   Pass 1 — match configured Service + Characteristic UUIDs exactly
//   Pass 2 — match any service by UUID prefix only
//   Pass 3 — subscribe to ANY notifiable characteristic
//   Pass 4 — poll any readable characteristic every 2 seconds
// ============================================================

class BleRepositoryImpl implements BleRepository {
  final SharedPreferences _prefs;

  BluetoothDevice? _connectedDevice;
  StreamSubscription<dynamic>? _charSubscription;
  StreamSubscription<dynamic>? _connStateSubscription;
  Timer? _pollTimer;
  Timer? _clockTimer; // ── Clock sync timer ─────────────────────

  final _tempController = StreamController<double?>.broadcast();
  final _connController = StreamController<ConnectionStatus>.broadcast();

  BleRepositoryImpl({required SharedPreferences prefs}) : _prefs = prefs;

  // ── Scan ──────────────────────────────────────────────────────
  @override
  Stream<List<BleDeviceEntity>> scanDevices() {
    FlutterBluePlus.startScan(
      timeout: Duration(seconds: AppConstants.bleScanDurationSeconds),
      androidUsesFineLocation: true,
    );
    return FlutterBluePlus.scanResults.map((results) {
      return results
          .where((r) => r.device.platformName.isNotEmpty)
          .map((r) => BleDeviceEntity(
                id: r.device.remoteId.str,
                name: r.device.platformName,
                macAddress: r.device.remoteId.str,
                rssi: r.rssi,
              ))
          .toList();
    });
  }

  @override
  Future<void> stopScan() => FlutterBluePlus.stopScan();

  // ── Connect ───────────────────────────────────────────────────
  @override
  Future<void> connectToDevice(String deviceId) async {
    try {
      _connController.add(ConnectionStatus.connecting);

      final device = BluetoothDevice.fromId(deviceId);
      _connectedDevice = device;

      await device.connect(
        license: License.nonprofit,
        autoConnect: false,
        timeout: const Duration(seconds: 15),
      );

      await savePreferredDevice(deviceId);

      // Discover and log all services + characteristics
      final services = await device.discoverServices();
      debugPrint('[BLE] ── Discovered Services ──────────────────');
      for (final s in services) {
        debugPrint('[BLE] Service: ${s.uuid}');
        for (final c in s.characteristics) {
          debugPrint('[BLE]   Char: ${c.uuid}'
              ' notify=${c.properties.notify}'
              ' indicate=${c.properties.indicate}'
              ' read=${c.properties.read}'
              ' write=${c.properties.write}');
        }
      }
      debugPrint('[BLE] ──────────────────────────────────────────');

      bool subscribed = false;

      // Pass 1: Exact UUID match (configured UUIDs)
      subscribed = await _subscribeByUuid(services,
          AppConstants.esp32ServiceUuid, AppConstants.temperatureCharUuid);

      // Pass 2: Match service UUID prefix + any notifiable char in that service
      if (!subscribed) {
        subscribed = await _subscribeByServicePrefix(
            services, AppConstants.esp32ServiceUuid);
      }

      // Pass 3: Any notifiable characteristic on any non-system service
      if (!subscribed) {
        debugPrint('[BLE] Trying any notify characteristic (pass 3)...');
        subscribed = await _subscribeAnyNotify(services);
      }

      // Pass 4: Poll any readable characteristic every 2 seconds
      if (!subscribed) {
        debugPrint(
            '[BLE] No notify char found — starting poll fallback (pass 4)...');
        await _startPolling(services);
      }

      _connController.add(ConnectionStatus.connected);
      _startClockSync(); // ── Start sending time to ESP32 every second ──

      // Monitor disconnection
      _connStateSubscription?.cancel();
      _connStateSubscription = device.connectionState.listen((state) {
        debugPrint('[BLE] Connection state changed: $state');
        if (state == BluetoothConnectionState.disconnected) {
          _pollTimer?.cancel();
          _charSubscription?.cancel();
          _stopClockSync(); // ── Stop clock sync on auto-disconnect ───────
          _connController.add(ConnectionStatus.disconnected);
        }
      });
    } catch (e) {
      debugPrint('[BLE] connectToDevice error: $e');
      _connController.add(ConnectionStatus.error);
      throw BleFailure('Gagal terhubung: $e');
    }
  }

  // ── Subscribe helpers ─────────────────────────────────────────

  Future<bool> _subscribeByUuid(
      List<BluetoothService> services, String svcUuid, String charUuid) async {
    for (final svc in services) {
      if (_uuidMatches(svc.uuid.str, svcUuid)) {
        for (final char in svc.characteristics) {
          if (_uuidMatches(char.uuid.str, charUuid)) {
            debugPrint('[BLE] Pass 1 match: svc=${svc.uuid} char=${char.uuid}');
            return _subscribe(char);
          }
        }
      }
    }
    return false;
  }

  Future<bool> _subscribeByServicePrefix(
      List<BluetoothService> services, String svcUuid) async {
    for (final svc in services) {
      if (_uuidMatches(svc.uuid.str, svcUuid)) {
        for (final char in svc.characteristics) {
          if (char.properties.notify || char.properties.indicate) {
            debugPrint('[BLE] Pass 2 match: svc=${svc.uuid} char=${char.uuid}');
            return _subscribe(char);
          }
        }
      }
    }
    return false;
  }

  Future<bool> _subscribeAnyNotify(List<BluetoothService> services) async {
    for (final svc in services) {
      // Skip standard Bluetooth system services
      final uuid = svc.uuid.str.toLowerCase();
      if (uuid.startsWith('0000180') ||
          uuid.startsWith('00001800') ||
          uuid.startsWith('00001801')) {
        continue;
      }

      for (final char in svc.characteristics) {
        if (char.properties.notify || char.properties.indicate) {
          debugPrint('[BLE] Pass 3 match: svc=${svc.uuid} char=${char.uuid}');
          return _subscribe(char);
        }
      }
    }
    // Retry without skipping system services as last resort
    for (final svc in services) {
      for (final char in svc.characteristics) {
        if (char.properties.notify || char.properties.indicate) {
          debugPrint('[BLE] Pass 3 fallback (incl. system): char=${char.uuid}');
          return _subscribe(char);
        }
      }
    }
    return false;
  }

  Future<void> _startPolling(List<BluetoothService> services) async {
    BluetoothCharacteristic? readChar;
    for (final svc in services) {
      for (final char in svc.characteristics) {
        if (char.properties.read) {
          readChar = char;
          break;
        }
      }
      if (readChar != null) break;
    }
    if (readChar == null) {
      debugPrint('[BLE] Pass 4: No readable characteristic found either!');
      return;
    }
    debugPrint('[BLE] Pass 4 polling char: ${readChar.uuid}');
    // Do an immediate first read
    try {
      final val = await readChar.read();
      _onData(val);
    } catch (e) {
      debugPrint('[BLE] Poll initial read error: $e');
    }
    // Poll every 2 seconds
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final val = await readChar!.read();
        _onData(val);
      } catch (e) {
        debugPrint('[BLE] Poll read error: $e');
      }
    });
  }

  Future<bool> _subscribe(BluetoothCharacteristic char) async {
    try {
      await char.setNotifyValue(true);
      _charSubscription?.cancel();
      _charSubscription = char.onValueReceived.listen(_onData);
      debugPrint('[BLE] ✓ Subscribed to: ${char.uuid}');

      // Trigger an immediate read so we don't wait for first notify
      if (char.properties.read) {
        try {
          final val = await char.read();
          if (val.isNotEmpty) _onData(val);
          debugPrint('[BLE] Initial read: $val');
        } catch (e) {
          debugPrint('[BLE] Initial read error (non-fatal): $e');
        }
      }
      return true;
    } catch (e) {
      debugPrint('[BLE] Subscribe error for ${char.uuid}: $e');
      return false;
    }
  }

  // ── UUID Matching ─────────────────────────────────────────────
  bool _uuidMatches(String a, String b) {
    String clean(String s) => s.toLowerCase().replaceAll('-', '');
    final la = clean(a);
    final lb = clean(b);
    if (la == lb) return true;
    // Handle short 16-bit UUIDs (4 hex chars)
    if (la.length == 4) return lb.contains(la);
    if (lb.length == 4) return la.contains(lb);
    // Handle 32-bit prefix
    if (la.length == 8) return lb.startsWith(la);
    if (lb.length == 8) return la.startsWith(lb);
    return false;
  }

  // ── Data Parsing ──────────────────────────────────────────────
  void _onData(List<int> data) {
    if (data.isEmpty) return;
    debugPrint('[BLE] Raw bytes (${data.length}): $data');

    final temp = _parse(data);
    if (temp != null) {
      debugPrint('[BLE] ✓ Temperature: $temp°C');
      if (temp >= AppConstants.minValidTemperature &&
          temp <= AppConstants.maxValidTemperature) {
        _tempController.add(temp);
      } else {
        debugPrint('[BLE] ✗ Out of valid range ($temp) — discarded');
      }
    } else {
      debugPrint('[BLE] ✗ Could not parse temperature from: $data');
    }
  }

  double? _parse(List<int> data) {
    // ── 1 & 2 & 3: Try UTF-8 string first ───────────────────
    try {
      final str = utf8.decode(data, allowMalformed: false).trim();
      debugPrint('[BLE] Decoded string: "$str"');

      if (str.startsWith('{')) {
        final json = jsonDecode(str) as Map<String, dynamic>;
        final val =
            json['temperature'] ?? json['temp'] ?? json['suhu'] ?? json['t'];
        if (val != null) return (val as num).toDouble();
      }

      // Plain decimal  e.g. "36.70" "36.70\r\n"
      final clean = str.replaceAll(RegExp(r'[^\d.]'), '');
      if (clean.isNotEmpty) {
        final d = double.tryParse(clean);
        if (d != null) return d;
      }
    } catch (_) {}

    // ── 4: Raw 4-byte IEEE-754 little-endian float ───────────
    if (data.length >= 4) {
      try {
        final bd = ByteData.sublistView(Uint8List.fromList(data.sublist(0, 4)));
        final f = bd.getFloat32(0, Endian.little);
        if (f.isFinite && f > 0 && f < 100) return f;
      } catch (_) {}
      // Also try big-endian
      try {
        final bd = ByteData.sublistView(Uint8List.fromList(data.sublist(0, 4)));
        final f = bd.getFloat32(0, Endian.big);
        if (f.isFinite && f > 0 && f < 100) return f;
      } catch (_) {}
    }

    // ── 5: 2-byte fixed-point little-endian (÷100) ───────────
    if (data.length == 2) {
      final raw = data[0] | (data[1] << 8);
      final v = raw / 100.0;
      if (v >= 10 && v <= 60) return v;
      // Also ÷10
      final v10 = raw / 10.0;
      if (v10 >= 10 && v10 <= 60) return v10;
    }

    // ── 6: Single byte integer ───────────────────────────────
    if (data.length == 1 && data[0] >= 20 && data[0] <= 50) {
      return data[0].toDouble();
    }

    return null;
  }

  // ── Disconnect ────────────────────────────────────────────────
  @override
  Future<void> disconnectDevice(String deviceId) async {
    try {
      _pollTimer?.cancel();
      _stopClockSync(); // ── Stop clock sync before disconnecting ──────────
      _charSubscription?.cancel();
      _connStateSubscription?.cancel();
      await _connectedDevice?.disconnect();
      _connectedDevice = null;
      _connController.add(ConnectionStatus.disconnected);
    } catch (e) {
      throw BleFailure('Gagal memutus: $e');
    }
  }

  // ── Streams ───────────────────────────────────────────────────
  @override
  Stream<double?> getTemperatureStream(String deviceId) =>
      _tempController.stream;

  @override
  Stream<ConnectionStatus> getConnectionStream(String deviceId) =>
      _connController.stream;

  @override
  Future<BleDeviceEntity?> getConnectedDevice() async {
    if (_connectedDevice == null) return null;
    return BleDeviceEntity(
      id: _connectedDevice!.remoteId.str,
      name: _connectedDevice!.platformName,
      macAddress: _connectedDevice!.remoteId.str,
      rssi: 0,
      connectionStatus: ConnectionStatus.connected,
    );
  }

  @override
  Future<void> savePreferredDevice(String deviceId) async =>
      _prefs.setString('preferred_device_id', deviceId);

  @override
  Future<String?> getPreferredDeviceId() async =>
      _prefs.getString('preferred_device_id');

  @override
  Future<void> sendCommand(String deviceId, String command) async {
    if (_connectedDevice == null) throw const BleFailure('Tidak ada perangkat');
    final services = await _connectedDevice!.discoverServices();

    for (final svc in services) {
      if (!_uuidMatches(svc.uuid.str, AppConstants.esp32ServiceUuid)) continue;
      for (final char in svc.characteristics) {
        if (_uuidMatches(char.uuid.str, AppConstants.commandCharUuid) &&
            (char.properties.write || char.properties.writeWithoutResponse)) {
          await char.write(utf8.encode(command));
          debugPrint('[BLE] Sent command via target char: $command');
          return;
        }
      }
    }

    for (final svc in services) {
      for (final char in svc.characteristics) {
        if (char.properties.write || char.properties.writeWithoutResponse) {
          await char.write(utf8.encode(command));
          debugPrint('[BLE] Sent command via fallback char: $command');
          return;
        }
      }
    }
    throw const BleFailure('Write characteristic not found');
  }

  // ── Clock Sync ────────────────────────────────────────────────
  /// Sends SET_TIME:HH:MM:SS to the ESP32 every second so the
  /// OLED always mirrors the smartphone clock.
  void _startClockSync() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_connectedDevice == null) return;
      final now = DateTime.now();
      final hh = now.hour.toString().padLeft(2, '0');
      final mm = now.minute.toString().padLeft(2, '0');
      final ss = now.second.toString().padLeft(2, '0');
      final command = 'SET_TIME:$hh:$mm:$ss';
      try {
        await sendCommand(_connectedDevice!.remoteId.str, command);
        debugPrint('[BLE] Clock sync: $command');
      } catch (e) {
        debugPrint('[BLE] Clock sync failed (non-fatal): $e');
      }
    });
    debugPrint('[BLE] Clock sync started');
  }

  /// Stops the clock sync timer.
  void _stopClockSync() {
    _clockTimer?.cancel();
    _clockTimer = null;
    debugPrint('[BLE] Clock sync stopped');
  }

  void dispose() {
    _pollTimer?.cancel();
    _clockTimer?.cancel();
    _charSubscription?.cancel();
    _connStateSubscription?.cancel();
    _tempController.close();
    _connController.close();
  }
}

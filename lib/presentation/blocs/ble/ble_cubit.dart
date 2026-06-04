import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/notification_service.dart';
import '../../../domain/entities/ble_device_entity.dart';
import '../../../domain/repositories/ble_repository.dart';
import '../../../domain/repositories/temperature_repository.dart';
import 'ble_state.dart';

// ============================================================
// ThermoWatch - BLE Cubit
//
// Buzzer flow via BLE:
//   ESP32 sends temperature → Flutter classifies locally for buzzer only
//   (Cloud Function still does the authoritative classification for Firestore)
//   Flutter sends "BUZZER_ON" command → ESP32 activates buzzer
//   Flutter sends "BUZZER_OFF" after 3 seconds
// ============================================================

class BleCubit extends Cubit<BleState> {
  final BleRepository _bleRepository;
  final TemperatureRepository _temperatureRepository;
  final NotificationService _notifService;
  String _userId;

  StreamSubscription<dynamic>? _scanSubscription;
  StreamSubscription<dynamic>? _tempSubscription;
  StreamSubscription<dynamic>? _connSubscription;

  String? _connectedDeviceId;
  int _reconnectAttempts = 0;
  Timer? _reconnectTimer;
  Timer? _buzzOffTimer;

  // Track last alerted temp to avoid repeat buzzing
  double? _lastAlertedTemp;
  DateTime? _lastAlertTime;

  BleCubit({
    required BleRepository bleRepository,
    required TemperatureRepository temperatureRepository,
    NotificationService? notificationService,
    required String userId,
  })  : _bleRepository = bleRepository,
        _temperatureRepository = temperatureRepository,
        _notifService = notificationService ?? NotificationService(),
        _userId = userId,
        super(BleInitial());

  void updateUserId(String userId) {
    _userId = userId;
    debugPrint('[BLE] userId updated: $_userId');
  }

  // ── Scan ──────────────────────────────────────────────────────
  Future<void> startScan() async {
    emit(const BleScanning());
    _scanSubscription?.cancel();
    _scanSubscription = _bleRepository.scanDevices().listen(
      (devices) {
        if (state is BleScanning) emit(BleScanning(devices: devices));
      },
      onError: (e) => emit(BleError(e.toString())),
    );
  }

  Future<void> stopScan() async {
    _scanSubscription?.cancel();
    await _bleRepository.stopScan();
    if (state is BleScanning) emit(BleDisconnected());
  }

  // ── Connect ───────────────────────────────────────────────────
  Future<void> connectDevice(BleDeviceEntity device) async {
    emit(BleConnecting(device.id));
    _connectedDeviceId = device.id;
    _reconnectAttempts = 0;

    try {
      await _bleRepository.connectToDevice(device.id);
      emit(BleConnected(
          device:
              device.copyWith(connectionStatus: ConnectionStatus.connected)));
      _startTemperatureStream(device.id);
      _listenConnectionState(device.id);
    } catch (e) {
      emit(BleError(e.toString()));
    }
  }

  // ── Temperature stream ────────────────────────────────────────
  void _startTemperatureStream(String deviceId) {
    _tempSubscription?.cancel();
    _tempSubscription =
        _bleRepository.getTemperatureStream(deviceId).listen((temp) async {
      if (temp == null) return;
      debugPrint('[BLE] Temp: $temp°C  uid: $_userId');

      if (state is BleConnected) {
        emit((state as BleConnected).copyWith(latestTemperature: temp));
      }

      // ── Buzzer alert via BLE ──────────────────────────────────
      await _handleBuzzerAlert(deviceId, temp);

      // ── Upload to Firebase ────────────────────────────────────
      if (_userId.isEmpty) return;
      try {
        await _temperatureRepository.uploadTemperature(
          userId: _userId,
          temperature: temp,
          timestamp: DateTime.now(),
          deviceId: deviceId,
        );
        debugPrint('[BLE] Uploaded ✓');
      } catch (e) {
        debugPrint('[BLE] Upload failed: $e');
      }
    });
  }

  /// Trigger buzzer on ESP32 via BLE write when temp is abnormal.
  /// Cooldown: only alert once per 30 seconds per event to avoid spamming.
  Future<void> _handleBuzzerAlert(String deviceId, double temp) async {
    final isFever = temp > AppConstants.normalMaxThreshold;
    final isHypo = temp < AppConstants.hypothermiaThreshold;

    if (!isFever && !isHypo) {
      // Normal — silence buzzer if it was on
      await _sendBuzzOff(deviceId);
      return;
    }

    // Cooldown check — don't re-buzz within 30 seconds of same alert
    final now = DateTime.now();
    final sameTempAlert =
        _lastAlertedTemp != null && (temp - _lastAlertedTemp!).abs() < 0.5;
    final withinCooldown = _lastAlertTime != null &&
        now.difference(_lastAlertTime!).inSeconds < 30;

    if (sameTempAlert && withinCooldown) return;

    _lastAlertedTemp = temp;
    _lastAlertTime = now;

    debugPrint('[BLE] Sending BUZZ command for temp $temp°C');

    // Send BLE command to ESP32
    await _sendBuzzOn(deviceId);

    // Show local notification as well
    if (isFever) {
      await _notifService.showFeverAlert(temp);
    } else {
      await _notifService.showHypothermiaAlert(temp);
    }

    // Auto-stop buzzer after 3 seconds
    _buzzOffTimer?.cancel();
    _buzzOffTimer = Timer(const Duration(seconds: 3), () {
      _sendBuzzOff(deviceId);
    });
  }

  Future<void> _sendBuzzOn(String deviceId) async {
    try {
      await _bleRepository.sendCommand(deviceId, 'BUZZER_ON');
      debugPrint('[BLE] BUZZER_ON sent ✓');
    } catch (e) {
      debugPrint('[BLE] BUZZER_ON failed (non-fatal): $e');
    }
  }

  Future<void> _sendBuzzOff(String deviceId) async {
    try {
      await _bleRepository.sendCommand(deviceId, 'BUZZER_OFF');
    } catch (e) {
      // Non-fatal — buzzer will stop on its own
    }
  }

  // ── Manual buzzer test (callable from UI) ─────────────────────
  Future<void> testBuzzer() async {
    if (_connectedDeviceId == null) return;
    await _sendBuzzOn(_connectedDeviceId!);
    _buzzOffTimer?.cancel();
    _buzzOffTimer = Timer(const Duration(seconds: 2), () {
      _sendBuzzOff(_connectedDeviceId!);
    });
  }

  // ── Connection state ──────────────────────────────────────────
  void _listenConnectionState(String deviceId) {
    _connSubscription?.cancel();
    _connSubscription =
        _bleRepository.getConnectionStream(deviceId).listen((status) {
      if (status == ConnectionStatus.disconnected) {
        _scheduleReconnect(deviceId);
      }
    });
  }

  void _scheduleReconnect(String deviceId) {
    if (_reconnectAttempts >= AppConstants.bleMaxReconnectAttempts) {
      emit(const BleError('Koneksi terputus — batas reconnect tercapai.'));
      return;
    }
    _reconnectAttempts++;
    emit(BleReconnecting(deviceId: deviceId, attempt: _reconnectAttempts));

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(
      Duration(seconds: AppConstants.bleReconnectDelaySeconds),
      () async {
        try {
          await _bleRepository.connectToDevice(deviceId);
          final device = BleDeviceEntity(
            id: deviceId,
            name: 'ESP32',
            macAddress: deviceId,
            rssi: 0,
            connectionStatus: ConnectionStatus.connected,
          );
          emit(BleConnected(device: device));
          _startTemperatureStream(deviceId);
          _listenConnectionState(deviceId);
          _reconnectAttempts = 0;
        } catch (_) {
          _scheduleReconnect(deviceId);
        }
      },
    );
  }

  Future<void> disconnectDevice() async {
    _reconnectTimer?.cancel();
    _buzzOffTimer?.cancel();
    _reconnectAttempts = AppConstants.bleMaxReconnectAttempts;
    _tempSubscription?.cancel();
    _connSubscription?.cancel();

    if (_connectedDeviceId != null) {
      await _sendBuzzOff(_connectedDeviceId!);
      await _bleRepository.disconnectDevice(_connectedDeviceId!);
    }
    emit(BleDisconnected());
  }

  @override
  Future<void> close() {
    _scanSubscription?.cancel();
    _tempSubscription?.cancel();
    _connSubscription?.cancel();
    _reconnectTimer?.cancel();
    _buzzOffTimer?.cancel();
    return super.close();
  }
}

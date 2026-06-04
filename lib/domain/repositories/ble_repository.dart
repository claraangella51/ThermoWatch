import '../entities/ble_device_entity.dart';

abstract class BleRepository {
  Stream<List<BleDeviceEntity>> scanDevices();
  Future<void> stopScan();
  Future<void> connectToDevice(String deviceId);
  Future<void> disconnectDevice(String deviceId);
  Stream<double?> getTemperatureStream(String deviceId);
  Stream<ConnectionStatus> getConnectionStream(String deviceId);
  Future<BleDeviceEntity?> getConnectedDevice();
  Future<void> savePreferredDevice(String deviceId);
  Future<String?> getPreferredDeviceId();
  Future<void> sendCommand(String deviceId, String command);
}

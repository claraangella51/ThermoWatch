import 'package:equatable/equatable.dart';
import '../../../domain/entities/ble_device_entity.dart';

abstract class BleState extends Equatable {
  const BleState();
  @override
  List<Object?> get props => [];
}

class BleInitial extends BleState {}

class BleScanning extends BleState {
  final List<BleDeviceEntity> devices;
  const BleScanning({this.devices = const []});
  @override
  List<Object?> get props => [devices];
}

class BleConnecting extends BleState {
  final String deviceId;
  const BleConnecting(this.deviceId);
  @override
  List<Object?> get props => [deviceId];
}

class BleConnected extends BleState {
  final BleDeviceEntity device;
  final double? latestTemperature;
  const BleConnected({required this.device, this.latestTemperature});
  @override
  List<Object?> get props => [device, latestTemperature];

  BleConnected copyWith({double? latestTemperature}) {
    return BleConnected(
      device: device,
      latestTemperature: latestTemperature ?? this.latestTemperature,
    );
  }
}

class BleDisconnected extends BleState {}

class BleReconnecting extends BleState {
  final String deviceId;
  final int attempt;
  const BleReconnecting({required this.deviceId, required this.attempt});
  @override
  List<Object?> get props => [deviceId, attempt];
}

class BleError extends BleState {
  final String message;
  const BleError(this.message);
  @override
  List<Object?> get props => [message];
}

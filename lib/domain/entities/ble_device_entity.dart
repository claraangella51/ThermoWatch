import 'package:equatable/equatable.dart';

enum ConnectionStatus { disconnected, scanning, connecting, connected, reconnecting, error }

class BleDeviceEntity extends Equatable {
  final String id;
  final String name;
  final String macAddress;
  final int rssi;
  final ConnectionStatus connectionStatus;
  final DateTime? lastConnected;

  const BleDeviceEntity({
    required this.id,
    required this.name,
    required this.macAddress,
    required this.rssi,
    this.connectionStatus = ConnectionStatus.disconnected,
    this.lastConnected,
  });

  BleDeviceEntity copyWith({
    ConnectionStatus? connectionStatus,
    int? rssi,
    DateTime? lastConnected,
  }) {
    return BleDeviceEntity(
      id: id,
      name: name,
      macAddress: macAddress,
      rssi: rssi ?? this.rssi,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      lastConnected: lastConnected ?? this.lastConnected,
    );
  }

  /// Connection quality 0-100
  int get signalQuality {
    if (rssi >= -50) return 100;
    if (rssi >= -60) return 80;
    if (rssi >= -70) return 60;
    if (rssi >= -80) return 40;
    if (rssi >= -90) return 20;
    return 5;
  }

  String get signalLabel {
    final q = signalQuality;
    if (q >= 80) return 'Excellent';
    if (q >= 60) return 'Good';
    if (q >= 40) return 'Fair';
    return 'Poor';
  }

  @override
  List<Object?> get props => [id, name, macAddress, rssi, connectionStatus, lastConnected];
}

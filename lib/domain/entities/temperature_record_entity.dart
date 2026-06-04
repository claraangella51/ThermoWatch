import 'package:equatable/equatable.dart';

class TemperatureRecordEntity extends Equatable {
  final String id;
  final String userId;
  final double temperature;
  final String status; // 'hypothermia' | 'normal' | 'fever'
  final DateTime timestamp;
  final String? deviceId;

  const TemperatureRecordEntity({
    required this.id,
    required this.userId,
    required this.temperature,
    required this.status,
    required this.timestamp,
    this.deviceId,
  });

  @override
  List<Object?> get props => [id, userId, temperature, status, timestamp, deviceId];
}

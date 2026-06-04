import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/temperature_record_entity.dart';

class TemperatureRecordModel extends TemperatureRecordEntity {
  const TemperatureRecordModel({
    required super.id,
    required super.userId,
    required super.temperature,
    required super.status,
    required super.timestamp,
    super.deviceId,
  });

  factory TemperatureRecordModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TemperatureRecordModel(
      id: doc.id,
      userId: (data['userId'] as String?) ?? '',
      temperature: (data['temperature'] as num).toDouble(),
      status: (data['status'] as String?) ?? 'unknown',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      deviceId: data['deviceId'] as String?,
    );
  }

  factory TemperatureRecordModel.fromEntity(TemperatureRecordEntity entity) {
    return TemperatureRecordModel(
      id: entity.id,
      userId: entity.userId,
      temperature: entity.temperature,
      status: entity.status,
      timestamp: entity.timestamp,
      deviceId: entity.deviceId,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'temperature': temperature,
      'status': status,
      'timestamp': Timestamp.fromDate(timestamp),
      if (deviceId != null) 'deviceId': deviceId,
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/notification_entity.dart';

class NotificationModel extends NotificationEntity {
  const NotificationModel({
    required super.id,
    required super.userId,
    required super.type,
    required super.title,
    required super.body,
    required super.timestamp,
    super.isRead,
    super.data,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      userId: (d['userId'] as String?) ?? '',
      type: _parseType((d['type'] as String?) ?? ''),
      title: (d['title'] as String?) ?? '',
      body: (d['body'] as String?) ?? '',
      timestamp: (d['timestamp'] as Timestamp).toDate(),
      isRead: (d['isRead'] as bool?) ?? false,
      data: d['data'] as Map<String, dynamic>?,
    );
  }

  static NotificationType _parseType(String type) {
    switch (type) {
      case 'fever_alert':
        return NotificationType.feverAlert;
      case 'hypothermia_alert':
        return NotificationType.hypothermiaAlert;
      case 'device_disconnected':
        return NotificationType.deviceDisconnected;
      case 'reconnection_alert':
        return NotificationType.reconnectionAlert;
      case 'critical_temperature':
        return NotificationType.criticalTemperature;
      default:
        return NotificationType.feverAlert;
    }
  }

  static String typeToString(NotificationType type) {
    switch (type) {
      case NotificationType.feverAlert:
        return 'fever_alert';
      case NotificationType.hypothermiaAlert:
        return 'hypothermia_alert';
      case NotificationType.deviceDisconnected:
        return 'device_disconnected';
      case NotificationType.reconnectionAlert:
        return 'reconnection_alert';
      case NotificationType.criticalTemperature:
        return 'critical_temperature';
    }
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'type': typeToString(type),
      'title': title,
      'body': body,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
      if (data != null) 'data': data,
    };
  }
}

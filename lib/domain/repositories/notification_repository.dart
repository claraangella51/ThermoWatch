import '../entities/notification_entity.dart';

abstract class NotificationRepository {
  Stream<List<NotificationEntity>> watchNotifications(String userId);
  Future<void> markAsRead(String userId, String notificationId);
  Future<void> deleteNotification(String userId, String notificationId);
  Future<void> clearAllNotifications(String userId);
  Future<int> getUnreadCount(String userId);
}

import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/notification_entity.dart';
import '../../../domain/repositories/notification_repository.dart';

abstract class NotificationsState extends Equatable {
  const NotificationsState();
  @override
  List<Object?> get props => [];
}

class NotificationsInitial extends NotificationsState {}
class NotificationsLoading extends NotificationsState {}

class NotificationsLoaded extends NotificationsState {
  final List<NotificationEntity> notifications;
  final int unreadCount;
  const NotificationsLoaded({required this.notifications, required this.unreadCount});
  @override
  List<Object?> get props => [notifications, unreadCount];
}

class NotificationsError extends NotificationsState {
  final String message;
  const NotificationsError(this.message);
  @override
  List<Object?> get props => [message];
}

class NotificationsCubit extends Cubit<NotificationsState> {
  final NotificationRepository _repo;
  StreamSubscription<dynamic>? _sub;

  NotificationsCubit({required NotificationRepository notificationRepository})
      : _repo = notificationRepository,
        super(NotificationsInitial());

  void watchNotifications(String userId) {
    emit(NotificationsLoading());
    _sub?.cancel();
    _sub = _repo.watchNotifications(userId).listen(
      (notifications) {
        final unread = notifications.where((n) => !n.isRead).length;
        emit(NotificationsLoaded(notifications: notifications, unreadCount: unread));
      },
      onError: (e) => emit(NotificationsError(e.toString())),
    );
  }

  Future<void> markAsRead(String userId, String notificationId) async {
    await _repo.markAsRead(userId, notificationId);
  }

  Future<void> deleteNotification(String userId, String notificationId) async {
    await _repo.deleteNotification(userId, notificationId);
  }

  Future<void> clearAll(String userId) async {
    await _repo.clearAllNotifications(userId);
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}

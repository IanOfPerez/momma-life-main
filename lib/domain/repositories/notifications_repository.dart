import 'package:mommolife/domain/entities/app_notification.dart';

abstract interface class NotificationsRepository {
  Stream<List<AppNotification>> watchAllNotifications();
  Stream<List<AppNotification>> watchUserNotifications(String userId);
  Stream<int> watchUnreadCount(String userId);
  Future<void> createNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    Map<String, dynamic>? data,
  });
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead(String userId);
}

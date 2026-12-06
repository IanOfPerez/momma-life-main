import 'package:mommolife/data/datasources/firestore_notifications_datasource.dart';
import 'package:mommolife/domain/entities/app_notification.dart';
import 'package:mommolife/domain/repositories/notifications_repository.dart';

class FirestoreNotificationsRepository implements NotificationsRepository {
  final FirestoreNotificationsDataSource _dataSource;

  FirestoreNotificationsRepository(this._dataSource);

  @override
  Stream<List<AppNotification>> watchAllNotifications() =>
      _dataSource.watchAllNotifications();

  @override
  Stream<List<AppNotification>> watchUserNotifications(String userId) =>
      _dataSource.watchUserNotifications(userId);

  @override
  Stream<int> watchUnreadCount(String userId) =>
      _dataSource.watchUnreadCount(userId);

  @override
  Future<void> createNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    Map<String, dynamic>? data,
  }) =>
      _dataSource.createNotification(
        userId: userId,
        title: title,
        body: body,
        type: type,
        data: data,
      );

  @override
  Future<void> markAsRead(String notificationId) =>
      _dataSource.markAsRead(notificationId);

  @override
  Future<void> markAllAsRead(String userId) =>
      _dataSource.markAllAsRead(userId);
}

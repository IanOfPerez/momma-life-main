import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mommolife/domain/entities/app_notification.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    if (kIsWeb) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized || kIsWeb) return;

    const androidDetails = AndroidNotificationDetails(
      'mommolife_notifications',
      'MommoLife Notifications',
      channelDescription: 'Notifications from MommoLife',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.show(id, title, body, details);
  }

  int _idFromNotification(AppNotification notif) {
    final hash = notif.id.hashCode;
    return hash & 0x7FFFFFFF;
  }

  void listenToNewNotifications(Stream<List<AppNotification>> stream) {
    if (kIsWeb) return;

    var previousIds = <String>{};

    stream.listen((notifications) {
      final currentIds = notifications.map((n) => n.id).toSet();
      final newNotifications =
          notifications.where((n) => !previousIds.contains(n.id)).toList();

      for (final notif in newNotifications) {
        showLocalNotification(
          id: _idFromNotification(notif),
          title: notif.title,
          body: notif.body,
        );
      }

      previousIds = currentIds;
    });
  }
}

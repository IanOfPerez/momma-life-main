/// Push/in-app notification record.
///
/// Mirrors the Firestore `notification_log/{notificationId}` doc (FCM push
/// notifications are also broadcast by Cloud Functions like
/// `notifyPatientOnAppointment`).
library;

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String? type;
  final bool read;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.type,
    this.read = false,
    required this.createdAt,
  });

  factory AppNotification.fromMap(
      String id, Map<String, dynamic> map) {
    return AppNotification(
      id: id,
      userId: map['userId']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      body: map['body']?.toString() ?? '',
      type: map['type']?.toString(),
      read: map['read'] as bool? ?? false,
      createdAt: _toDateTime(map['createdAt'] ?? map['sentAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'read': read,
        'createdAt': createdAt,
      };
}

DateTime _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return DateTime.now();
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return DateTime.now();
  }
}
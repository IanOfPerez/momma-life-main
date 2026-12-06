import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mommolife/domain/entities/app_notification.dart';

class FirestoreNotificationsDataSource {
  static const _collection = 'notification_log';

  FirebaseFirestore? _firestore;
  final List<AppNotification> _memory = [];
  final _controller = StreamController<List<AppNotification>>.broadcast();

  FirestoreNotificationsDataSource() {
    try {
      _firestore = FirebaseFirestore.instance;
    } catch (_) {
      _firestore = null;
    }
    _seedDemo();
  }

  bool get isFirestoreAvailable => _firestore != null;

  Stream<List<AppNotification>> watchAllNotifications() async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_collection)
          .snapshots()
          .map((snap) {
        final list = snap.docs
            .map((d) => AppNotification.fromMap(d.id, d.data()))
            .toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });
      return;
    }
    yield List<AppNotification>.from(_memory);
    yield* _controller.stream.map((_) => List<AppNotification>.from(_memory));
  }

  Stream<List<AppNotification>> watchUserNotifications(String userId) async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_collection)
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((snap) {
        final list = snap.docs
            .map((d) => AppNotification.fromMap(d.id, d.data()))
            .toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });
      return;
    }
    final filtered = _memory.where((n) => n.userId == userId).toList();
    yield filtered;
    yield* _controller.stream
        .map((_) => _memory.where((n) => n.userId == userId).toList());
  }

  Stream<int> watchUnreadCount(String userId) async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_collection)
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((snap) => snap.docs
              .where((d) => d.data()['read'] != true)
              .length);
      return;
    }
    final count = _memory.where((n) => n.userId == userId && !n.read).length;
    yield count;
    yield* _controller.stream.map(
        (_) => _memory.where((n) => n.userId == userId && !n.read).length);
  }

  Future<void> createNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    Map<String, dynamic>? data,
  }) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore.collection(_collection).add({
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'read': false,
        'data': data,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return;
    }
    final notif = AppNotification(
      id: 'notif-${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      title: title,
      body: body,
      type: type,
      read: false,
      createdAt: DateTime.now(),
    );
    _memory.insert(0, notif);
    _controller.add(_memory);
  }

  Future<void> markAsRead(String notificationId) async {
    final firestore = _firestore;
    if (firestore != null) {
      try {
        await firestore
            .collection(_collection)
            .doc(notificationId)
            .update({'read': true});
      } catch (_) {}
      return;
    }
    final index = _memory.indexWhere((n) => n.id == notificationId);
    if (index >= 0) {
      _memory[index] = AppNotification(
        id: _memory[index].id,
        userId: _memory[index].userId,
        title: _memory[index].title,
        body: _memory[index].body,
        type: _memory[index].type,
        read: true,
        createdAt: _memory[index].createdAt,
      );
      _controller.add(_memory);
    }
  }

  Future<void> markAllAsRead(String userId) async {
    final firestore = _firestore;
    if (firestore != null) {
      try {
        final snap = await firestore
            .collection(_collection)
            .where('userId', isEqualTo: userId)
            .get();
        final batch = firestore.batch();
        for (final doc in snap.docs) {
          if (doc.data()['read'] != true) {
            batch.update(doc.reference, {'read': true});
          }
        }
        await batch.commit();
      } catch (_) {}
      return;
    }
    for (var i = 0; i < _memory.length; i++) {
      if (_memory[i].userId == userId && !_memory[i].read) {
        _memory[i] = AppNotification(
          id: _memory[i].id,
          userId: _memory[i].userId,
          title: _memory[i].title,
          body: _memory[i].body,
          type: _memory[i].type,
          read: true,
          createdAt: _memory[i].createdAt,
        );
      }
    }
    _controller.add(_memory);
  }

  void _seedDemo() {
    final now = DateTime.now();
    _memory
      ..add(AppNotification(
        id: 'notif-1',
        userId: 'demo-user',
        title: 'Appointment Confirmed',
        body: 'Your prenatal checkup with Dr. Jenkins is confirmed for tomorrow at 10:00 AM.',
        type: 'appointment',
        read: false,
        createdAt: now.subtract(const Duration(minutes: 15)),
      ))
      ..add(AppNotification(
        id: 'notif-2',
        userId: 'demo-user',
        title: 'New Event Available',
        body: 'Join our "Preparing for Labor" seminar this Saturday. Limited seats available.',
        type: 'event',
        read: false,
        createdAt: now.subtract(const Duration(hours: 2)),
      ))
      ..add(AppNotification(
        id: 'notif-3',
        userId: 'demo-user',
        title: 'Lab Results Ready',
        body: 'Your recent blood work results are now available. Tap to view.',
        type: 'lab',
        read: true,
        createdAt: now.subtract(const Duration(days: 1)),
      ))
      ..add(AppNotification(
        id: 'notif-4',
        userId: 'demo-user',
        title: 'System Maintenance',
        body: 'Scheduled maintenance on Sept 20, 2026 from 2:00 AM to 4:00 AM.',
        type: 'system',
        read: true,
        createdAt: now.subtract(const Duration(days: 3)),
      ));

    _controller.add(_memory);
  }
}

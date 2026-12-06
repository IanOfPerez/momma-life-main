import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mommolife/domain/entities/event.dart';

/// Firestore datasource for `events` + `events/{id}/participants`.
class FirestoreEventsDataSource {
  static const _events = 'events';
  static const _participants = 'participants';

  FirebaseFirestore? _firestore;
  final List<Event> _eventMemory = [];
  final _eventsController = StreamController<List<Event>>.broadcast();

  FirestoreEventsDataSource() {
    try {
      _firestore = FirebaseFirestore.instance;
    } catch (_) {
      _firestore = null;
    }
    _seedDemo();
  }

  Stream<List<Event>> watchEvents() async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_events)
          .where('status', isEqualTo: 'published')
          .orderBy('startsAt')
          .snapshots()
          .map((snap) {
        final list =
            snap.docs.map((d) => Event.fromMap(d.id, d.data())).toList();
        return list;
      });
      return;
    }
    yield _eventMemory;
    yield* _eventsController.stream.map((_) => _eventMemory);
  }

  Stream<List<Event>> watchRegisteredEvents(String userId) async* {
    final firestore = _firestore;
    if (firestore != null) {
      // Query all events where the user has a participant doc.
      yield* firestore
          .collectionGroup(_participants)
          .where('userId', isEqualTo: userId)
          .snapshots()
          .asyncMap((snap) async {
        final eventIds =
            snap.docs.map((d) => d.reference.parent.parent!.id).toList();
        if (eventIds.isEmpty) return <Event>[];
        final eventDocs = await Future.wait(
          eventIds.map((id) => firestore.collection(_events).doc(id).get()),
        );
        return eventDocs
            .where((d) => d.exists)
            .map((d) => Event.fromMap(d.id, d.data()!))
            .toList();
      });
      return;
    }
    // In-memory: return empty for demo mode.
    yield const <Event>[];
  }

  Future<void> registerForEvent(String eventId, String userId) async {
    final firestore = _firestore;
    if (firestore != null) {
      final batch = firestore.batch();
      batch.set(
        firestore.collection(_events).doc(eventId).collection(_participants).doc(userId),
        {
          'userId': userId,
          'registeredAt': FieldValue.serverTimestamp(),
        },
      );
      batch.update(firestore.collection(_events).doc(eventId), {
        'registeredCount': FieldValue.increment(1),
      });
      await batch.commit();
      return;
    }
  }

  Future<void> unregisterFromEvent(String eventId, String userId) async {
    final firestore = _firestore;
    if (firestore != null) {
      final batch = firestore.batch();
      batch.delete(
        firestore.collection(_events).doc(eventId).collection(_participants).doc(userId),
      );
      batch.update(firestore.collection(_events).doc(eventId), {
        'registeredCount': FieldValue.increment(-1),
      });
      await batch.commit();
      return;
    }
  }

  Future<bool> isRegistered(String eventId, String userId) async {
    final firestore = _firestore;
    if (firestore != null) {
      final doc = await firestore
          .collection(_events)
          .doc(eventId)
          .collection(_participants)
          .doc(userId)
          .get();
      return doc.exists;
    }
    return false;
  }

  void _seedDemo() {
    final now = DateTime.now();
    _eventMemory.addAll([
      Event(
        id: 'event-1',
        title: 'Postpartum Wellness & Future Planning',
        description:
            'Learn about postpartum recovery, mental health, and planning for your family\'s future with expert guidance.',
        location: 'Online (Zoom)',
        type: 'online',
        startsAt: now.add(const Duration(days: 3)),
        status: 'published',
        capacity: 50,
        registeredCount: 12,
      ),
      Event(
        id: 'event-2',
        title: 'Healthy Spacing & Family Consulting',
        description:
            'A session on birth spacing options, fertility awareness, and family planning consultations.',
        location: 'Clinic - Room 3',
        type: 'clinic',
        startsAt: now.add(const Duration(days: 10)),
        status: 'published',
        capacity: 30,
        registeredCount: 8,
      ),
      Event(
        id: 'event-3',
        title: 'Baby Nutrition & Breastfeeding 101',
        description:
            'Covers exclusive breastfeeding, introducing solids, and nutrition tips for the first year.',
        location: 'Online (Zoom)',
        type: 'online',
        startsAt: now.add(const Duration(days: 17)),
        status: 'published',
        capacity: 100,
        registeredCount: 25,
      ),
    ]);
  }
}

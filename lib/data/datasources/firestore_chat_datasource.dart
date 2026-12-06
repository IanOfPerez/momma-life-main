import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:mommolife/domain/entities/chat_conversation.dart';
import 'package:mommolife/domain/entities/chat_message.dart';

/// Firestore datasource for `conversations/{id}` (thread metadata) and
/// `conversations/{id}/messages` subcollection, with an in-memory demo seed
/// (mock-data mode) mirroring the existing System Bot / Midwife and the
/// admin Ask-a-Midwife threads.
///
/// Unread counts are stored per user (`unread: {userId: count}`) so the same
/// conversation doc is correct for both patients and clinic staff.
class FirestoreChatDataSource {
  static const _conversations = 'conversations';

  FirebaseFirestore? _firestore;
  final List<ChatConversation> _conversationMemory = [];
  final Map<String, List<ChatMessage>> _messageMemory = {};
  final _conversationsController =
      StreamController<List<ChatConversation>>.broadcast();
  final _messagesController =
      StreamController<List<ChatMessage>>.broadcast();

  FirestoreChatDataSource() {
    try {
      _firestore = FirebaseFirestore.instance;
    } catch (_) {
      _firestore = null;
    }
    _seedDemo();
  }

  bool get isFirestoreAvailable => _firestore != null;

  // ── Conversations ───────────────────────────────────────────────────
  Stream<List<ChatConversation>> watchConversations(
    String userId, {
    bool clinicInbox = false,
  }) async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_conversations)
          .where('participantIds', arrayContains: userId)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => ChatConversation.fromMap(
                  id: d.id, map: d.data(), viewerId: userId))
              .toList()
            ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt)));
      return;
    }
    final list = _forUser(userId);
    yield list;
    yield* _conversationsController.stream.map((_) => _forUser(userId));
  }

  List<ChatConversation> _forUser(String userId) {
    final list = _conversationMemory
        .where((c) => userId == 'demo-user' || (_conversationsFor[c.id]?.contains(userId) ?? true))
        .toList()
      ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    return list
        .map((c) => c.copyWith(unreadCount: _unreadFor(c.id, userId)))
        .toList();
  }

  int _unreadFor(String conversationId, String userId) {
    final unread = _unreadMemory[conversationId];
    if (unread == null) return 0;
    return unread[userId] ?? 0;
  }

  // ── Messages ────────────────────────────────────────────────────────
  Stream<List<ChatMessage>> watchMessages(String conversationId) async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_conversations)
          .doc(conversationId)
          .collection('messages')
          .orderBy('sentAt', descending: true)
          .limit(200)
          .snapshots()
          .handleError((e, st) {
            debugPrint('[FirestoreChatDataSource] watchMessages($conversationId) ERROR: $e');
          })
          .map((snap) => snap.docs
              .map((d) => ChatMessage.fromMap(
                  d.id, conversationId, d.data()))
              .toList());
      return;
    }
    yield _messageMemory[conversationId] ?? const <ChatMessage>[];
    yield* _messagesController.stream
        .map((_) => _messageMemory[conversationId] ?? const <ChatMessage>[]);
  }

  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String text,
  }) async {
    final message = ChatMessage(
      id: 'm-${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: senderId,
      text: text,
      sentAt: DateTime.now(),
    );
    final firestore = _firestore;
    if (firestore != null) {
      final conversationRef =
          firestore.collection(_conversations).doc(conversationId);
      await conversationRef.collection('messages').add(message.toMap());
      final snapshot = await conversationRef.get();
      final participants = (snapshot.data()?['participantIds'] as List?)?.cast<String>() ??
          <String>[];
      final updates = <String, dynamic>{
        'lastMessage': text,
        'lastMessageAt': message.sentAt,
      };
      for (final p in participants) {
        if (p != senderId) updates['unread.$p'] = FieldValue.increment(1);
      }
      await conversationRef.update(updates);
      return;
    }
    _messageMemory.putIfAbsent(conversationId, () => []).insert(0, message);
    final index = _conversationMemory.indexWhere((c) => c.id == conversationId);
    if (index >= 0) {
      _conversationMemory[index] = _conversationMemory[index].copyWith(
        lastMessage: text,
        lastMessageAt: message.sentAt,
      );
    }
    final participants = _conversationsFor[conversationId] ?? <String>[];
    final unreadMap = _unreadMemory.putIfAbsent(conversationId, () => {});
    for (final p in participants) {
      if (p != senderId) unreadMap[p] = (unreadMap[p] ?? 0) + 1;
    }
    _conversationsController.add(_conversationMemory);
    _messagesController.add(_messageMemory[conversationId]!);
  }

  Future<void> markRead(String conversationId, String viewerId) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore.collection(_conversations).doc(conversationId).update({
        'unread.$viewerId': 0,
      }).catchError((_) {});
      return;
    }
    _unreadMemory.putIfAbsent(conversationId, () => {})[viewerId] = 0;
    _conversationsController.add(_conversationMemory);
  }

  Future<ChatConversation> getOrCreateConversation({
    required String patientId,
    required String patientName,
    required String staffId,
    required String staffName,
    required String viewerId,
  }) async {
    String initials(String name) => name
        .split(' ')
        .where((n) => n.isNotEmpty)
        .map((n) => n[0])
        .take(2)
        .join()
        .toUpperCase();

    final conversationId = 'conv-$patientId-$staffId';

    final firestore = _firestore;
    if (firestore != null) {
      final existing = await firestore
          .collection(_conversations)
          .where('patientId', isEqualTo: patientId)
          .where('staffId', isEqualTo: staffId)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        final doc = existing.docs.first;
        return ChatConversation.fromMap(
            id: doc.id, map: doc.data(), viewerId: viewerId);
      }
      final now = DateTime.now();
      final data = <String, dynamic>{
        'participantIds': [patientId, staffId],
        'patientId': patientId,
        'staffId': staffId,
        'peer': {
          'id': staffId,
          'name': staffName,
          'initials': initials(staffName),
          'type': 'midwife',
          'online': true,
        },
        'patient': {
          'id': patientId,
          'name': patientName,
          'initials': initials(patientName),
          'type': 'patient',
          'online': false,
        },
        'unread': {patientId: 0, staffId: 0},
        'lastMessage': '',
        'lastMessageAt': now,
        'createdAt': now,
      };
      await firestore.collection(_conversations).doc(conversationId).set(data);
      return ChatConversation.fromMap(
          id: conversationId, map: data, viewerId: viewerId);
    }

    ChatConversation? existingMem;
    for (final c in _conversationMemory) {
      if (c.id == conversationId ||
          (c.patientId == patientId && c.staffId == staffId)) {
        existingMem = c;
        break;
      }
    }
    if (existingMem != null) return existingMem;

    final conversation = ChatConversation(
      id: conversationId,
      patientId: patientId,
      staffId: staffId,
      peerId: viewerId == patientId ? staffId : patientId,
      peerName: viewerId == patientId ? staffName : patientName,
      peerInitials: initials(viewerId == patientId ? staffName : patientName),
      peerType: viewerId == patientId ? PeerType.midwife : PeerType.patient,
      lastMessage: '',
      lastMessageAt: DateTime.now(),
    );
    _conversationMemory.insert(0, conversation);
    _conversationsFor[conversation.id] = [patientId, staffId];
    _conversationsController.add(_conversationMemory);
    return conversation;
  }

  // ── Demo seed ───────────────────────────────────────────────────────
  final Map<String, List<String>> _conversationsFor = {
    'conv-demo-user-clinic': ['demo-user', 'clinic'],
    'conv-demo-user-midwife': ['demo-user', 'midwife'],
    'conv-elena-clinic': ['elena', 'clinic'],
    'conv-andrew-clinic': ['andrew', 'clinic'],
    'conv-irman-clinic': ['irman', 'clinic'],
    'conv-leena-luch-clinic': ['leena-luch', 'clinic'],
    'conv-leena-clinic': ['leena', 'clinic'],
    'conv-andrea-clinic': ['andrea', 'clinic'],
    'conv-ann-clinic': ['ann', 'clinic'],
    'conv-julie-clinic': ['julie', 'clinic'],
    'conv-jean-clinic': ['jean', 'clinic'],
  };
  final Map<String, Map<String, int>> _unreadMemory = {
    'conv-demo-user-midwife': {'demo-user': 1},
    'conv-elena-clinic': {'clinic': 1},
    'conv-andrew-clinic': {'clinic': 1},
    'conv-jean-clinic': {'clinic': 1},
  };

  void _seedDemo() {
    final now = DateTime.now();
    ChatConversation conversation(String id, PeerType type, String name,
            String initials, String last,
            {bool online = false, String? patientId, String? staffId}) =>
        ChatConversation(
          id: id,
          patientId: patientId,
          staffId: staffId,
          peerId: type == PeerType.bot ? 'system' : id,
          peerName: name,
          peerInitials: initials,
          peerType: type,
          lastMessage: last,
          lastMessageAt: now.subtract(const Duration(minutes: 42)),
          online: online,
        );

    _conversationMemory
      ..add(conversation(
        'conv-demo-user-clinic',
        PeerType.bot,
        'System Bot',
        'SB',
        'Welcome to MommaLife chat! You are currently in Trimester 2...',
        patientId: 'demo-user',
        staffId: 'clinic',
      ))
      ..add(conversation(
        'conv-demo-user-midwife',
        PeerType.midwife,
        'Staff',
        'MS',
        'Good plan. Keep an eye on it, and we can check your iron levels...',
        online: true,
        patientId: 'demo-user',
        staffId: 'midwife',
      ));

    _messageMemory['conv-demo-user-clinic'] = [
      ChatMessage(
        id: 'm-sb-1',
        conversationId: 'conv-demo-user-clinic',
        senderId: 'system',
        text:
            'Welcome to MommaLife chat! You are currently in Trimester 2 (Week 24). Let me know if you need assistance with appointment reminders or health tips!',
        sentAt: now.subtract(const Duration(days: 1, hours: 2)),
      ),
    ];

    _messageMemory['conv-demo-user-midwife'] = [
      ChatMessage(
        id: 'm-mw-5',
        conversationId: 'conv-demo-user-midwife',
        senderId: 'midwife',
        text:
            'Good plan. Keep an eye on it, and we can check your iron levels at your appointment tomorrow at 10:00 AM. See you then!',
        sentAt: now.subtract(const Duration(days: 1, hours: 1)),
      ),
      ChatMessage(
        id: 'm-mw-4',
        conversationId: 'conv-demo-user-midwife',
        senderId: 'demo-user',
        text: 'No dizziness, just feeling sluggish after lunch.',
        sentAt: now.subtract(const Duration(days: 1, hours: 1, minutes: 2)),
      ),
      ChatMessage(
        id: 'm-mw-3',
        conversationId: 'conv-demo-user-midwife',
        senderId: 'midwife',
        text: 'Are you experiencing any dizziness or headaches along with the fatigue?',
        sentAt: now.subtract(const Duration(days: 1, hours: 1, minutes: 4)),
      ),
      ChatMessage(
        id: 'm-mw-2',
        conversationId: 'conv-demo-user-midwife',
        senderId: 'midwife',
        text:
            "Hi Janne! It's very common to have energy fluctuations. However, make sure you're staying hydrated and taking those prenatal vitamins we discussed.",
        sentAt: now.subtract(const Duration(days: 1, hours: 1, minutes: 6)),
      ),
      ChatMessage(
        id: 'm-mw-1',
        conversationId: 'conv-demo-user-midwife',
        senderId: 'demo-user',
        text:
            "Hi Dr. Sarah, I've been feeling a bit more tired than usual this week. Is that normal for the second trimester?",
        sentAt: now.subtract(const Duration(days: 1, hours: 1, minutes: 8)),
      ),
    ];

    _seedPatientThreads(now);
  }

  void _seedPatientThreads(DateTime now) {
    final threads = <String, (String, String, String)>{
      'elena': ('Elena Williams', 'E',
          'Okay, I will track my readings. If it stays high, should I schedule a visit?'),
      'andrew': ('Andrew Simmons', 'A', 'Have you called them?'),
      'irman': ('Irman', 'I', 'Typing.'),
      'leena-luch': ('Leena Luch', 'L', 'Hello, may I know my next schedule...'),
      'leena': ('Leena', 'L', 'Do you know which...'),
      'andrea': ('Andrea Jermaine', 'A', 'Sent an audio message'),
      'ann': ('Ann Crump', 'A', 'Sent a photo'),
      'julie': ('Julie Black', 'J', 'Thank You'),
      'jean': ('Jean Walker', 'J', 'Excellent work!'),
    };

    threads.forEach((patientId, spec) {
      final conversationId = 'conv-$patientId-clinic';
      _conversationMemory.add(ChatConversation(
        id: conversationId,
        patientId: patientId,
        staffId: 'clinic',
        peerId: patientId,
        peerName: spec.$1,
        peerInitials: spec.$2,
        peerType: PeerType.patient,
        lastMessage: spec.$3,
        lastMessageAt:
            now.subtract(Duration(minutes: patientId == 'elena' ? 20 : 60 + patientId.length * 3)),
      ));
      final patientGreeting = <String, String>{
        'elena':
            "Hello, I've been feeling unwell. My blood pressure has been high for the past few days. Should I be worried?",
        'andrew': 'Good afternoon, I would like an update on my appointment.',
        'leena-luch': 'Hello, may I know my next schedule?',
        'julie': 'Thank You for the help!',
        'jean': 'Excellent work!',
      };
      final greeting = patientGreeting[patientId] ?? 'Hi, quick question about my baby.';
      var messages = [
        ChatMessage(
          id: 'm-$patientId-1',
          conversationId: conversationId,
          senderId: patientId,
          text: greeting,
          sentAt: now.subtract(const Duration(days: 1, hours: 3)),
        ),
        ChatMessage(
          id: 'm-$patientId-2',
          conversationId: conversationId,
          senderId: 'clinic',
          text: 'Hi there! How can we help you today?',
          sentAt: now.subtract(const Duration(days: 1, hours: 2)),
        ),
      ];
      if (patientId == 'elena') {
        messages = [
          ...messages,
          ChatMessage(
            id: 'm-elena-3',
            conversationId: conversationId,
            senderId: 'clinic',
            text:
                'Can you share your recent readings? Also, have you experienced dizziness, headaches, or chest discomfort?',
            sentAt: now.subtract(const Duration(days: 1, hours: 1)),
          ),
          ChatMessage(
            id: 'm-elena-4',
            conversationId: conversationId,
            senderId: 'elena',
            text: 'My readings were 140/90 and 145/92. No headaches, but I feel fatigued.',
            sentAt: now.subtract(const Duration(days: 1, hours: 1, minutes: 2)),
          ),
          ChatMessage(
            id: 'm-elena-5',
            conversationId: conversationId,
            senderId: 'elena',
            text:
                "Okay, I'll track my readings. If it stays high, should I schedule a visit?",
            sentAt: now.subtract(const Duration(days: 1, minutes: 18)),
          ),
        ];
      }
      _messageMemory[conversationId] = messages.reversed.toList();
    });
  }
}
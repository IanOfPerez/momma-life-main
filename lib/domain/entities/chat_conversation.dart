/// A 1:1 thread between a patient and the clinic (or the System Bot).
///
/// Stored as `conversations/{conversationId}` with a `participantIds` array
/// and a per-user `unread` map. The per-user unread count is resolved by the
/// datasource into [unreadCount] depending on who is watching.
library;

enum PeerType { bot, midwife, patient, staff }

class ChatConversation {
  final String id;
  final String? patientId;
  final String? staffId;
  final String peerId;
  final String peerName;
  final String peerInitials;
  final PeerType peerType;
  final String lastMessage;
  final DateTime lastMessageAt;
  final int unreadCount;
  final bool online;

  const ChatConversation({
    required this.id,
    this.patientId,
    this.staffId,
    required this.peerId,
    required this.peerName,
    required this.peerInitials,
    this.peerType = PeerType.midwife,
    this.lastMessage = '',
    required this.lastMessageAt,
    this.unreadCount = 0,
    this.online = false,
  });

  ChatConversation copyWith({
    String? lastMessage,
    DateTime? lastMessageAt,
    int? unreadCount,
  }) =>
      ChatConversation(
        id: id,
        patientId: patientId,
        staffId: staffId,
        peerId: peerId,
        peerName: peerName,
        peerInitials: peerInitials,
        peerType: peerType,
        lastMessage: lastMessage ?? this.lastMessage,
        lastMessageAt: lastMessageAt ?? this.lastMessageAt,
        unreadCount: unreadCount ?? this.unreadCount,
        online: online,
      );

  factory ChatConversation.fromMap({
    required String id,
    required Map<String, dynamic> map,
    required String viewerId,
  }) {
    final patientId = map['patientId']?.toString() ?? '';
    final staffId = map['staffId']?.toString() ?? '';
    final staffPeer = map['peer'] as Map<String, dynamic>?;
    final patientPeer = map['patient'] as Map<String, dynamic>?;
    final unread = map['unread'] as Map<String, dynamic>? ?? const {};
    final unreadCount = (unread[viewerId] as num?)?.toInt() ?? 0;

    final viewerIsPatient =
        viewerId.isNotEmpty && patientId.isNotEmpty && viewerId == patientId;
    final source = viewerIsPatient
        ? staffPeer
        : (patientPeer ??
            <String, dynamic>{
              'id': patientId,
              'name': patientPeer?['name'] ?? 'Patient',
              'initials': _initialsFrom(patientPeer?['name']?.toString() ?? ''),
              'type': 'patient',
              'online': false,
            });

    return ChatConversation(
      id: id,
      patientId: patientId.isEmpty ? null : patientId,
      staffId: staffId.isEmpty ? null : staffId,
      peerId: source?['id']?.toString() ?? '',
      peerName: source?['name']?.toString() ?? '',
      peerInitials: source?['initials']?.toString() ??
          _initialsFrom(source?['name']?.toString() ?? ''),
      peerType: _peerTypeFrom(source?['type']?.toString()),
      lastMessage: map['lastMessage']?.toString() ?? '',
      lastMessageAt: _toDateTime(map['lastMessageAt']),
      unreadCount: unreadCount,
      online: source?['online'] as bool? ?? false,
    );
  }
}

String _initialsFrom(String name) => name
    .split(' ')
    .where((n) => n.isNotEmpty)
    .map((n) => n[0])
    .take(2)
    .join()
    .toUpperCase();

PeerType _peerTypeFrom(String? value) {
  for (final type in PeerType.values) {
    if (type.name == value) return type;
  }
  return PeerType.midwife;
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
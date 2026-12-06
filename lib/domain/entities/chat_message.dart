/// Message within a chat conversation.
///
/// Stored under `conversations/{conversationId}/messages/{messageId}`.
library;

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.sentAt,
  });

  factory ChatMessage.fromMap(String id, String conversationId,
      Map<String, dynamic> map) {
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: map['senderId']?.toString() ?? '',
      text: map['text']?.toString() ?? '',
      sentAt: _toDateTime(map['sentAt'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'senderId': senderId,
        'text': text,
        'sentAt': sentAt,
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
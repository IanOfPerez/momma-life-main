import 'package:mommolife/domain/entities/chat_conversation.dart';
import 'package:mommolife/domain/entities/chat_message.dart';

abstract interface class ChatRepository {
  /// Threads visible to [userId]. Unread counts are resolved per-user.
  /// When [clinicInbox] is true, staff/admin see every clinic conversation.
  Stream<List<ChatConversation>> watchConversations(
    String userId, {
    bool clinicInbox = false,
  });

  Stream<List<ChatMessage>> watchMessages(String conversationId);

  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String text,
  });

  Future<void> markRead(String conversationId, String userId);

  Future<ChatConversation> getOrCreateConversation({
    required String patientId,
    required String patientName,
    required String staffId,
    required String staffName,
    required String viewerId,
  });
}

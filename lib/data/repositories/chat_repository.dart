import 'package:mommolife/data/datasources/firestore_chat_datasource.dart';
import 'package:mommolife/domain/entities/chat_conversation.dart';
import 'package:mommolife/domain/entities/chat_message.dart';
import 'package:mommolife/domain/repositories/chat_repository.dart';

class FirestoreChatRepository implements ChatRepository {
  final FirestoreChatDataSource _dataSource;

  FirestoreChatRepository(this._dataSource);

  @override
  Stream<List<ChatConversation>> watchConversations(
    String userId, {
    bool clinicInbox = false,
  }) =>
      _dataSource.watchConversations(userId, clinicInbox: clinicInbox);

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) =>
      _dataSource.watchMessages(conversationId);

  @override
  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String text,
  }) =>
      _dataSource.sendMessage(
        conversationId: conversationId,
        senderId: senderId,
        text: text,
      );

  @override
  Future<void> markRead(String conversationId, String userId) =>
      _dataSource.markRead(conversationId, userId);

  @override
  Future<ChatConversation> getOrCreateConversation({
    required String patientId,
    required String patientName,
    required String staffId,
    required String staffName,
    required String viewerId,
  }) =>
      _dataSource.getOrCreateConversation(
        patientId: patientId,
        patientName: patientName,
        staffId: staffId,
        staffName: staffName,
        viewerId: viewerId,
      );
}

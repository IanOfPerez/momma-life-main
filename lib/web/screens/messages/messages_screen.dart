import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/chat_conversation.dart';
import 'package:mommolife/domain/entities/chat_message.dart';
import 'package:mommolife/domain/entities/patient.dart';

class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});

  @override
  ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends ConsumerState<MessagesScreen> {
  String? _selectedConversationId;
  final _messageController = TextEditingController();
  bool _markedRead = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    final conversationId = _selectedConversationId;
    if (text.isEmpty || conversationId == null) return;
    await ref.read(chatRepositoryProvider).sendMessage(
          conversationId: conversationId,
          senderId: ref.read(webStaffIdProvider),
          text: text,
        );
    if (!mounted) return;
    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final conversationsAsync = ref.watch(clinicConversationsProvider);
    final conversations =
        conversationsAsync.valueOrNull ?? const <ChatConversation>[];

    if (_selectedConversationId == null && conversations.isNotEmpty) {
      _selectedConversationId = conversations.first.id;
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ask-a-Midwife',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF4A2D2D)),
          ),
          const Divider(
            color: Color(0xFFE0E0E0),
            thickness: 1,
            height: 13,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 700) {
                  return _buildChatListPanel(conversations);
                }
                return Row(
                  children: [
                    SizedBox(
                      width: 340,
                      child: _buildChatListPanel(conversations),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: _buildConversationPanel(conversations),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Chat List Panel ──────────────────────────────────────────
  Widget _buildChatListPanel(List<ChatConversation> conversations) {
    return Container(
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildChatListHeader(),
          const SizedBox(height: 12),
          _buildSearchInput(),
          const SizedBox(height: 12),
          Expanded(child: _buildContactList(conversations)),
        ],
      ),
    );
  }

  Widget _buildChatListHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Chat',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF4A2D2D)),
        ),
        Row(
          children: [
            _buildSmallIconBtn(Icons.person_add_alt_1, onTap: _startNewChat),
          ],
        ),
      ],
    );
  }

  Widget _buildSmallIconBtn(IconData icon, {VoidCallback? onTap}) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: AdminColors.pageBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 16, color: Colors.grey.shade500),
        onPressed: onTap,
      ),
    );
  }

  Future<void> _startNewChat() async {
    List<Patient> firestorePatients = [];
    try {
      firestorePatients = await ref.read(patientsProvider.future);
    } catch (_) {}

    final patients = firestorePatients.isNotEmpty
        ? firestorePatients
        : [
            const Patient(id: '1', name: 'Maria Santos', email: 'maria.santos@email.com', phone: '0917-123-4567'),
            const Patient(id: '2', name: 'Juan Dela Cruz', email: 'juan.dc@email.com', phone: '0918-234-5678'),
            const Patient(id: '3', name: 'Ana Reyes', email: 'ana.reyes@email.com', phone: '0919-345-6789'),
            const Patient(id: '4', name: 'Jose Garcia', email: 'jose.g@email.com', phone: '0920-456-7890'),
          ];
    if (!mounted) return;
    final selected = await showDialog<Patient>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('New conversation'),
          content: SizedBox(
            width: 360,
            height: 400,
            child: patients.isEmpty
                ? const Text('No patients found.')
                : ListView.builder(
                    itemCount: patients.length,
                    itemBuilder: (context, index) {
                      final p = patients[index];
                      return ListTile(
                        title: Text(p.name),
                        subtitle: Text(p.email),
                        onTap: () => Navigator.pop(context, p),
                      );
                    },
                  ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    final user = ref.read(currentUserProvider).valueOrNull;
    final staffId = ref.read(webStaffIdProvider);
    final staffName = (user?.name.isNotEmpty ?? false) ? user!.name : 'Clinic';
    final conversation =
        await ref.read(chatRepositoryProvider).getOrCreateConversation(
              patientId: selected.id,
              patientName: selected.name,
              staffId: staffId,
              staffName: staffName,
              viewerId: staffId,
            );
    if (!mounted) return;
    setState(() {
      _selectedConversationId = conversation.id;
      _markedRead = false;
    });
  }

  Widget _buildSearchInput() {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: AdminColors.pageBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        style: const TextStyle(fontSize: 12),
        decoration: InputDecoration(
          hintText: 'Search patient or chat...',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          prefixIcon: Icon(Icons.search, size: 16, color: Colors.grey.shade400),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
  }

  Widget _buildContactList(List<ChatConversation> conversations) {
    if (conversations.isEmpty) {
      return const Center(
        child: Text('No conversations found.',
            style: TextStyle(color: Colors.grey)),
      );
    }
    return ListView.separated(
      itemCount: conversations.length,
      separatorBuilder: (_, _) => const SizedBox(height: 2),
      itemBuilder: (context, index) =>
          _buildContactItem(conversations[index]),
    );
  }

  Widget _buildContactItem(ChatConversation conversation) {
    final isSelected = _selectedConversationId == conversation.id;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedConversationId = conversation.id;
          _markedRead = false;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected
              ? AdminColors.sidebarBg.withValues(alpha: 0.7)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AdminColors.activeNav.withValues(alpha: 0.5)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            _buildContactAvatar(conversation, isSelected),
            const SizedBox(width: 12),
            Expanded(child: _buildContactInfo(conversation)),
          ],
        ),
      ),
    );
  }

  Widget _buildContactAvatar(ChatConversation conversation, bool isActive) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor:
              isActive ? AdminColors.primary.withValues(alpha: 0.15) : Colors.grey.shade200,
          child: Text(
            conversation.peerInitials.isNotEmpty
                ? conversation.peerInitials
                : conversation.peerName.isNotEmpty
                    ? conversation.peerName[0]
                    : '?',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isActive ? AdminColors.primary : Colors.grey.shade600,
            ),
          ),
        ),
        if (conversation.online)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildContactInfo(ChatConversation conversation) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                conversation.peerName,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4A3333)),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(_timeOf(conversation.lastMessageAt),
                style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
          ],
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                conversation.lastMessage.isEmpty
                    ? 'Say hello...'
                    : conversation.lastMessage,
                style: TextStyle(
                    fontSize: 11, color: Colors.grey.shade500),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (conversation.unreadCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                width: 18,
                height: 18,
                decoration:
                    const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                child: Center(
                  child: Text(
                    '${conversation.unreadCount}',
                    style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ── Conversation Panel ───────────────────────────────────────
  Widget _buildConversationPanel(List<ChatConversation> conversations) {
    if (conversations.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: AdminColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AdminColors.cardBorder),
        ),
        child: const Center(
          child: Text('No conversations yet.',
              style: TextStyle(color: Colors.grey)),
        ),
      );
    }
    final conversation = conversations.firstWhere(
      (c) => c.id == _selectedConversationId,
      orElse: () => conversations.first,
    );
    return Container(
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Column(
        children: [
          _buildChatHeader(conversation),
          Expanded(child: _buildMessagesArea(conversation)),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildChatHeader(ChatConversation conversation) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AdminColors.primary.withValues(alpha: 0.15),
            child: Text(
              conversation.peerInitials.isNotEmpty
                  ? conversation.peerInitials
                  : conversation.peerName[0],
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conversation.peerName,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4A3333)),
                ),
                const SizedBox(height: 2),
                Text(
                  conversation.online
                      ? 'Online'
                      : 'Clinic conversation',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesArea(ChatConversation conversation) {
    final staffId = ref.read(webStaffIdProvider);
    final messagesAsync =
        ref.watch(messagesForConversationProvider(conversation.id));
    final messages = messagesAsync.valueOrNull ?? const <ChatMessage>[];

    if (!_markedRead && !messagesAsync.isLoading) {
      _markedRead = true;
      ref
          .read(chatRepositoryProvider)
          .markRead(conversation.id, staffId);
    }

    return Container(
      color: AdminColors.pageBg.withValues(alpha: 0.3),
      child: messages.isEmpty
          ? const Center(
              child: Text('No messages yet.',
                  style: TextStyle(color: Colors.grey)),
            )
          : ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                final isMe = msg.senderId == staffId;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildMessageBubble(msg, conversation, isMe),
                );
              },
            ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, ChatConversation conversation, bool isMe) {
    final senderName = ref.watch(userNamesProvider(msg.senderId));
    final senderInitials = ref.watch(userInitialsProvider(msg.senderId));
    
    if (isMe) {
      return _buildOutgoingBubble(msg, senderName, senderInitials);
    } else {
      return _buildIncomingBubble(msg, senderName, senderInitials, conversation);
    }
  }

  Widget _buildOutgoingBubble(ChatMessage msg, String senderName, String senderInitials) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_timeOf(msg.sentAt),
                style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
            const SizedBox(width: 8),
            Text(senderName,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4A3333))),
            const SizedBox(width: 10),
            CircleAvatar(
              radius: 14,
              backgroundColor: AdminColors.primary.withValues(alpha: 0.15),
              child: Text(senderInitials,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.primary)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFA3655C),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(msg.text,
              style: const TextStyle(
                  fontSize: 12, color: Colors.white, height: 1.5)),
        ),
      ],
    );
  }

  Widget _buildIncomingBubble(ChatMessage msg, String senderName, String senderInitials, ChatConversation conversation) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: Colors.grey.shade200,
          child: Text(
            senderInitials,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade600),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(senderName,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4A3333))),
                  const SizedBox(width: 8),
                  Text(_timeOf(msg.sentAt),
                      style: TextStyle(
                          fontSize: 10, color: Colors.grey.shade400)),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AdminColors.pageBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AdminColors.cardBorder),
                ),
                child: Text(msg.text,
                    style: TextStyle(
                        fontSize: 12,
                        color: AdminColors.textPrimary,
                        height: 1.5)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Input Bar ────────────────────────────────────────────────
  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 38,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade200),
                borderRadius: BorderRadius.circular(10),
              ),
              child: TextField(
                controller: _messageController,
                style: const TextStyle(fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'Type your message here...',
                  hintStyle:
                      TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AdminColors.primary,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.send, size: 16, color: Colors.white),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }

  String _timeOf(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${dt.hour >= 12 ? 'PM' : 'AM'}';
  }
}
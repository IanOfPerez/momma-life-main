import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/entities/chat_conversation.dart';
import 'package:mommolife/mobile/screens/chat/chat_room_screen.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  Future<void> _newChat(BuildContext context, WidgetRef ref) async {
    final allUsers = await ref
        .read(usersDataSourceProvider)
        .watchStaffUsers()
        .first
        .timeout(const Duration(seconds: 10), onTimeout: () => const <AppUser>[]);
    final staffList = allUsers
        .where((u) => u.role == UserRole.staff || u.role == UserRole.admin)
        .toList();

    if (!context.mounted) return;

    if (staffList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No staff members found.')),
      );
      return;
    }

    final selectedStaff = await showModalBottomSheet<AppUser>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _StaffSelectionSheet(staffList: staffList),
    );

    if (selectedStaff == null || !context.mounted) return;

    final patientId = ref.read(mobilePatientIdProvider);
    final user = ref.read(currentUserProvider).valueOrNull;

    try {
      final conversation =
          await ref.read(chatRepositoryProvider).getOrCreateConversation(
                patientId: patientId,
                patientName: (user?.name.isNotEmpty ?? false) ? user!.name : 'Patient',
                staffId: selectedStaff.id,
                staffName: selectedStaff.name.isNotEmpty ? selectedStaff.name : selectedStaff.email,
                viewerId: patientId,
              );
      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomScreen(conversation: conversation),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start chat: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientId = ref.watch(mobilePatientIdProvider);
    final conversationsAsync = ref.watch(conversationsForUserProvider(patientId));
    final conversations = conversationsAsync.valueOrNull ?? const <ChatConversation>[];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _newChat(context, ref),
              icon: const Icon(Icons.add_comment_outlined, size: 18),
              label: Text(
                'New chat',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              style: TextButton.styleFrom(foregroundColor: AppColors.warmBrown),
            ),
          ),
        ),
        Expanded(
          child: Container(
            color: AppColors.cream,
            padding: const EdgeInsets.all(16),
            child: conversations.isEmpty
                ? _buildEmptyState(context, ref)
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.blush.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      children: conversations
                          .map((conversation) => Column(
                                children: [
                                  _buildChatItem(context, conversation),
                                  if (conversation != conversations.last)
                                    const Divider(
                                        height: 1, color: AppColors.border),
                                ],
                              ))
                          .toList(),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'No conversations yet. Start a chat with your clinic.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => _newChat(context, ref),
            child: const Text('New chat'),
          ),
        ],
      ),
    );
  }

  Widget _buildChatItem(BuildContext context, ChatConversation conversation) {
    final isBot = conversation.peerType == PeerType.bot;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ChatRoomScreen(conversation: conversation),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isBot
                        ? AppColors.warmBrown
                        : AppColors.blush,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isBot
                        ? const Icon(Icons.smart_toy_outlined,
                            color: Colors.white, size: 22)
                        : Text(
                            conversation.peerInitials,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                if (conversation.online)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ),
                if (conversation.unreadCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${conversation.unreadCount}',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        conversation.peerName,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        _timeOf(conversation.lastMessageAt),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    conversation.lastMessage.isEmpty
                        ? 'Say hello to get started...'
                        : conversation.lastMessage,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: conversation.unreadCount > 0
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                      fontWeight: conversation.unreadCount > 0
                          ? FontWeight.w500
                          : FontWeight.normal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timeOf(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${dt.hour >= 12 ? 'PM' : 'AM'}';
  }
}

class _StaffSelectionSheet extends StatelessWidget {
  final List<AppUser> staffList;

  const _StaffSelectionSheet({required this.staffList});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.6,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.dustyRose,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Start a chat with',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Flexible(
            child: staffList.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No staff available at the moment.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: staffList.length,
                    separatorBuilder: (_, _) => const Divider(
                        height: 1, indent: 72, color: AppColors.border),
                    itemBuilder: (context, index) {
                      final staff = staffList[index];
                      return _buildStaffItem(context, staff);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffItem(BuildContext context, AppUser staff) {
    final displayName = staff.name.isNotEmpty ? staff.name : staff.email;
    final initials = displayName
        .split(' ')
        .where((n) => n.isNotEmpty)
        .map((n) => n[0])
        .take(2)
        .join()
        .toUpperCase();

    return InkWell(
      onTap: () => Navigator.pop(context, staff),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.warmBrown,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  initials,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    staff.role.name[0].toUpperCase() + staff.role.name.substring(1),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/app_notification.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/web/widgets/create_notification_dialog.dart';

class NotificationDropdown extends ConsumerStatefulWidget {
  final Widget child;

  const NotificationDropdown({super.key, required this.child});

  static OverlayEntry? _currentEntry;

  static void toggle(BuildContext context, WidgetRef ref) {
    if (_currentEntry != null) {
      _currentEntry!.remove();
      _currentEntry = null;
      return;
    }
    final entry = OverlayEntry(
      builder: (_) => NotificationDropdownOverlay(
        onDismiss: () {
          _currentEntry?.remove();
          _currentEntry = null;
        },
      ),
    );
    _currentEntry = entry;
    Overlay.of(context).insert(entry);
  }

  @override
  ConsumerState<NotificationDropdown> createState() =>
      _NotificationDropdownState();
}

class _NotificationDropdownState extends ConsumerState<NotificationDropdown> {
  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class NotificationDropdownOverlay extends ConsumerStatefulWidget {
  final VoidCallback onDismiss;

  const NotificationDropdownOverlay({super.key, required this.onDismiss});

  @override
  ConsumerState<NotificationDropdownOverlay> createState() =>
      _NotificationDropdownOverlayState();
}

class _NotificationDropdownOverlayState
    extends ConsumerState<NotificationDropdownOverlay> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final userId = currentUser?.id ?? 'demo-user';
    final isStaff = currentUser?.role == UserRole.admin ||
        currentUser?.role == UserRole.staff;

    final notificationsAsync = ref.watch(notificationsForUserProvider(userId));

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onDismiss,
            behavior: HitTestBehavior.translucent,
          ),
        ),
        Positioned(
          top: 65,
          right: 80,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            shadowColor: Colors.black26,
            child: Container(
              width: 420,
              height: 520,
              decoration: BoxDecoration(
                color: AdminColors.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.cardBorder),
              ),
              child: Column(
                children: [
                  _buildHeader(isStaff, userId),
                  const Divider(height: 1, color: AdminColors.divider),
                  Expanded(
                    child: notificationsAsync.when(
                      data: (notifications) => notifications.isEmpty
                          ? _buildEmptyState()
                          : _buildNotificationList(notifications, userId),
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AdminColors.primary,
                          strokeWidth: 2,
                        ),
                      ),
                      error: (_, _) => _buildEmptyState(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(bool isStaff, String userId) {
    final unreadAsync = ref.watch(unreadNotificationCountProvider);
    final unreadCount = unreadAsync.valueOrNull ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(
            'Notifications',
            style: GoogleFonts.fredoka(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AdminColors.textPrimary,
            ),
          ),
          if (unreadCount > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AdminColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$unreadCount',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
          const Spacer(),
          if (unreadCount > 0)
            GestureDetector(
              onTap: () async {
                await ref
                    .read(notificationsRepositoryProvider)
                    .markAllAsRead(userId);
              },
              child: Text(
                'Mark all read',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.primary,
                ),
              ),
            ),
          if (isStaff) ...[
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () {
                widget.onDismiss();
                showCreateNotificationDialog(context);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AdminColors.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add, size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      'Create',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.notifications_none,
            size: 48,
            color: AdminColors.textLight,
          ),
          const SizedBox(height: 12),
          Text(
            'No notifications yet',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AdminColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Notifications will appear here',
            style: GoogleFonts.nunito(
              fontSize: 11,
              color: AdminColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList(
      List<AppNotification> notifications, String userId) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: notifications.length,
      itemBuilder: (context, index) {
        final notif = notifications[index];
        return _NotificationCard(
          notification: notif,
          onTap: () async {
            if (!notif.read) {
              await ref
                  .read(notificationsRepositoryProvider)
                  .markAsRead(notif.id);
            }
          },
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback? onTap;

  const _NotificationCard({required this.notification, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color:
              notification.read ? Colors.transparent : AdminColors.accentCream,
          border: const Border(
            bottom: BorderSide(color: AdminColors.divider, width: 0.5),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildIcon(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: notification.read
                                ? FontWeight.w600
                                : FontWeight.w700,
                            color: AdminColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (!notification.read)
                        Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: const BoxDecoration(
                            color: AdminColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notification.body,
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      color: AdminColors.textMuted,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _timeAgo(notification.createdAt),
                    style: GoogleFonts.nunito(
                      fontSize: 10,
                      color: AdminColors.textLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIcon() {
    final (icon, color) = _iconForType(notification.type);
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }

  (IconData, Color) _iconForType(String? type) {
    return switch (type) {
      'appointment' => (Icons.calendar_today, Colors.blue),
      'lab' => (Icons.science, Colors.purple),
      'event' => (Icons.event, AdminColors.accentCoral),
      'message' => (Icons.message, Colors.teal),
      _ => (Icons.info_outline, Colors.grey),
    };
  }

  String _timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dateTime);
  }
}

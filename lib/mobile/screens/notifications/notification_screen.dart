import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/domain/entities/app_notification.dart';
import 'package:mommolife/mobile/screens/notifications/notification_detail_screen.dart';

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(mobilePatientIdProvider);
    final notificationsAsync = ref.watch(notificationsForUserProvider(userId));

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.warmBrown,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Notifications',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return _buildEmptyState();
          }
          final grouped = _groupByTime(notifications);
          return _buildNotificationList(context, ref, grouped, userId);
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (_, _) => _buildEmptyState(),
      ),
    );
  }

  Map<String, List<AppNotification>> _groupByTime(
      List<AppNotification> notifications) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekAgo = today.subtract(const Duration(days: 7));

    final todayList = <AppNotification>[];
    final weekList = <AppNotification>[];
    final olderList = <AppNotification>[];

    for (final notif in notifications) {
      final notifDate = DateTime(
        notif.createdAt.year,
        notif.createdAt.month,
        notif.createdAt.day,
      );
      if (!notifDate.isBefore(today)) {
        todayList.add(notif);
      } else if (!notifDate.isBefore(weekAgo)) {
        weekList.add(notif);
      } else {
        olderList.add(notif);
      }
    }

    return {
      if (todayList.isNotEmpty) 'Today': todayList,
      if (weekList.isNotEmpty) 'This Week': weekList,
      if (olderList.isNotEmpty) 'Earlier': olderList,
    };
  }

  Widget _buildNotificationList(
    BuildContext context,
    WidgetRef ref,
    Map<String, List<AppNotification>> grouped,
    String userId,
  ) {
    final hasUnread =
        grouped.values.any((list) => list.any((n) => !n.read));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasUnread)
            _buildSectionHeader(
              'Today',
              showMarkAll: grouped.containsKey('Today'),
              onMarkAllRead: () async {
                await ref
                    .read(notificationsRepositoryProvider)
                    .markAllAsRead(userId);
              },
            ),
          for (final entry in grouped.entries) ...[
            if (!hasUnread || entry.key != 'Today')
              _buildSectionHeader(entry.key),
            const SizedBox(height: 10),
            for (final notif in entry.value) ...[
              _buildNotifCard(
                notification: notif,
                onTap: () async {
                  if (!notif.read) {
                    await ref
                        .read(notificationsRepositoryProvider)
                        .markAsRead(notif.id);
                  }
                  if (context.mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            NotificationDetailScreen(notification: notif),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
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
            size: 64,
            color: AppColors.dustyRose,
          ),
          const SizedBox(height: 16),
          Text(
            'No notifications yet',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Notifications will appear here',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, {bool showMarkAll = false, VoidCallback? onMarkAllRead}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        if (showMarkAll)
          TextButton(
            onPressed: onMarkAllRead,
            child: Text(
              'Mark all read',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.primary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNotifCard({
    required AppNotification notification,
    VoidCallback? onTap,
  }) {
    final (icon, _) = _iconForType(notification.type);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color:
              notification.read ? Colors.white : const Color(0xFFFBF0ED),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: notification.read
                ? AppColors.border
                : AppColors.dustyRose.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.dustyRose.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      children: [
                        TextSpan(
                          text: '${notification.title}: ',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        TextSpan(text: notification.body),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _timeAgo(notification.createdAt),
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: AppColors.textMuted,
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

  (IconData, Color) _iconForType(String? type) {
    return switch (type) {
      'appointment' => (Icons.calendar_today, Colors.blue),
      'lab' => (Icons.science, Colors.purple),
      'event' => (Icons.event, AppColors.coral),
      'message' => (Icons.message, Colors.teal),
      _ => (Icons.info_outline, AppColors.textMuted),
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

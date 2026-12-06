import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/web/widgets/notification_dropdown.dart';

class WebHeader extends ConsumerWidget {
  final VoidCallback? onMenuTap;

  const WebHeader({super.key, this.onMenuTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider).valueOrNull;

    return Container(
      height: 57,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AdminColors.sidebarBg,
        border: Border(bottom: BorderSide(color: AdminColors.sidebarBorder)),
      ),
      child: Row(
        children: [
          if (onMenuTap != null)
            IconButton(
              onPressed: onMenuTap,
              icon: const Icon(Icons.menu, size: 20),
              color: AdminColors.textPrimary,
            ),
          _buildLogo(),
          const SizedBox(width: 16),
          _buildSearchBar(),
          const Spacer(),
          _buildActions(currentUser, ref, context),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Image.asset(
      'assets/images/logo.png',
      height: 38,
      fit: BoxFit.contain,
    );
  }

  Widget _buildSearchBar() {
    return Expanded(
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 2,
              ),
            ],
          ),
          child: TextField(
            style: GoogleFonts.nunito(fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Search',
              hintStyle: GoogleFonts.nunito(color: Colors.grey.shade400, fontSize: 12),
              prefixIcon: Icon(Icons.search, size: 16, color: Colors.grey.shade400),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActions(AppUser? currentUser, WidgetRef ref, BuildContext context) {
    return Row(
      children: [
        _buildCircleButton(icon: Icons.settings_outlined),
        const SizedBox(width: 8),
        _buildNotificationButton(ref, context),
        const SizedBox(width: 12),
        _buildAvatarDropdown(currentUser, ref),
      ],
    );
  }

  Widget _buildCircleButton({required IconData icon}) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 2,
          ),
        ],
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 16, color: Colors.grey.shade600),
        onPressed: () {},
      ),
    );
  }

  Widget _buildNotificationButton(WidgetRef ref, BuildContext context) {
    final unreadCount = ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;

    return GestureDetector(
      onTap: () => NotificationDropdown.toggle(context, ref),
      child: Stack(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 2,
                ),
              ],
            ),
            child: Icon(Icons.notifications_outlined, size: 16, color: Colors.grey.shade600),
          ),
          if (unreadCount > 0)
            Positioned(
              top: 4,
              right: 5,
              child: Container(
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    unreadCount > 9 ? '9+' : '$unreadCount',
                    style: GoogleFonts.nunito(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAvatarDropdown(AppUser? currentUser, WidgetRef ref) {
    return Builder(
      builder: (context) => PopupMenuButton<String>(
        onSelected: (value) async {
          if (value == 'logout') {
            final authService = ref.read(authServiceProvider);
            await authService.logout();
            if (context.mounted) {
              context.go('/admin/login');
            }
          }
        },
        itemBuilder: (context) => [
          if (currentUser != null) ...[
            PopupMenuItem<String>(
              enabled: false,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentUser.name.isNotEmpty ? currentUser.name : 'User',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    currentUser.email,
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      color: AdminColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    currentUser.role.name.toUpperCase(),
                    style: GoogleFonts.nunito(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AdminColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(),
          ],
          PopupMenuItem<String>(
            value: 'logout',
            child: Row(
              children: [
                Icon(Icons.logout, size: 16, color: Colors.red),
                const SizedBox(width: 8),
                Text('Logout', style: TextStyle(color: Colors.red)),
              ],
            ),
          ),
        ],
        child: Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 2)),
          ),
          child: CircleAvatar(
            radius: 16,
            backgroundColor: AdminColors.primary,
            child: Text(
              _getInitials(currentUser?.name ?? 'User'),
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }
}
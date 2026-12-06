import 'package:flutter/material.dart';
import 'package:mommolife/core/theme/admin_colors.dart';

class WebSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavItemTap;
  final VoidCallback onLogout;
  final bool isAdmin;

  const WebSidebar({
    super.key,
    required this.selectedIndex,
    required this.onNavItemTap,
    required this.onLogout,
    this.isAdmin = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      color: AdminColors.sidebarBg,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildClinicSubtitle(),
                  const SizedBox(height: 20),
                  _buildSection(
                    title: 'Main Menu',
                    items: [
                      _NavItemData(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Dashboard', index: 0),
                    ],
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 16),
                    _buildSection(
                      title: 'Content',
                      items: [
                        _NavItemData(icon: Icons.article_outlined, activeIcon: Icons.article, label: 'Articles', index: 9),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  _buildSection(
                    title: 'Clinic',
                    items: [
                      _NavItemData(icon: Icons.people_outline, activeIcon: Icons.people, label: 'Patients', index: 1),
                      _NavItemData(icon: Icons.point_of_sale_outlined, activeIcon: Icons.point_of_sale, label: 'Transactions', index: 10),
                      if (isAdmin)
                        _NavItemData(icon: Icons.badge_outlined, activeIcon: Icons.badge, label: 'Staff', index: 2),
                      _NavItemData(icon: Icons.calendar_today_outlined, activeIcon: Icons.calendar_today, label: 'Appointments', index: 3),
                      _NavItemData(icon: Icons.medical_services_outlined, activeIcon: Icons.medical_services, label: 'Services', index: 4),
                      _NavItemData(icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2, label: 'Packages', index: 5),
                      _NavItemData(icon: Icons.chat_outlined, activeIcon: Icons.chat, label: 'Messages', index: 6),
                      _NavItemData(icon: Icons.backup_outlined, activeIcon: Icons.backup, label: 'Backup', index: 11),
                    ],
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 16),
                    _buildSection(
                      title: 'Administration',
                      items: [
                        _NavItemData(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Users', index: 7),
                        _NavItemData(icon: Icons.description_outlined, activeIcon: Icons.description, label: 'Reports', index: 8),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          _buildBottomActions(),
        ],
      ),
    );
  }

  Widget _buildClinicSubtitle() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        'Telewik Maternity Clinic\nand Family Planning',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w600,
          color: AdminColors.textMuted,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required List<_NavItemData> items}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AdminColors.textMuted,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...items.map((item) => _buildNavItem(item)),
      ],
    );
  }

  Widget _buildNavItem(_NavItemData item) {
    final isActive = selectedIndex == item.index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: isActive ? AdminColors.activeNav : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onNavItemTap(item.index),
          hoverColor: AdminColors.activeNav.withValues(alpha: 0.35),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  isActive ? item.activeIcon : item.icon,
                  size: 18,
                  color: isActive ? AdminColors.textPrimary : AdminColors.textMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive ? AdminColors.textPrimary : AdminColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActions() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
        
         
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onLogout,
              style: OutlinedButton.styleFrom(
                foregroundColor: AdminColors.textPrimary,
                side: const BorderSide(color: Color(0xFFE0E0E0)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Logout', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int index;

  const _NavItemData({required this.icon, required this.activeIcon, required this.label, required this.index});
}

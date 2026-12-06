import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/web/widgets/web_sidebar.dart';
import 'package:mommolife/web/widgets/web_header.dart';

class DesktopLayout extends ConsumerWidget {
  final Widget child;

  const DesktopLayout({super.key, required this.child});

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/admin/dashboard')) return 0;
    if (location.startsWith('/admin/patients')) return 1;
    if (location.startsWith('/admin/pos')) return 10;
    if (location.startsWith('/admin/staff')) return 2;
    if (location.startsWith('/admin/appointments')) return 3;
    if (location.startsWith('/admin/services')) return 4;
    if (location.startsWith('/admin/packages')) return 5;
    if (location.startsWith('/admin/messages')) return 6;
    if (location.startsWith('/admin/users')) return 7;
    if (location.startsWith('/admin/reports')) return 8;
    if (location.startsWith('/admin/articles')) return 9;
    if (location.startsWith('/admin/backup')) return 11;
    return 0;
  }

  void _onNavItemTap(BuildContext context, int index) {
    switch (index) {
      case 0: context.go('/admin/dashboard'); break;
      case 1: context.go('/admin/patients'); break;
      case 10: context.go('/admin/pos'); break;
      case 2: context.go('/admin/staff'); break;
      case 3: context.go('/admin/appointments'); break;
      case 4: context.go('/admin/services'); break;
      case 5: context.go('/admin/packages'); break;
      case 6: context.go('/admin/messages'); break;
      case 7: context.go('/admin/users'); break;
      case 8: context.go('/admin/reports'); break;
      case 9: context.go('/admin/articles'); break;
      case 11: context.go('/admin/backup'); break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final isAdmin = currentUser?.role == UserRole.admin;

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 900;
    final selectedIndex = _selectedIndex(context);

    return Scaffold(
      backgroundColor: AdminColors.pageBg,
      body: Column(
        children: [
          WebHeader(
            onMenuTap: isMobile ? () {} : null,
          ),
          Expanded(
            child: Row(
              children: [
                if (!isMobile)
                  WebSidebar(
                    selectedIndex: selectedIndex,
                    onNavItemTap: (index) => _onNavItemTap(context, index),
                    onLogout: () => context.go('/admin/login'),
                    isAdmin: isAdmin,
                  ),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
      drawer: isMobile
          ? Drawer(
              child: WebSidebar(
                selectedIndex: selectedIndex,
                onNavItemTap: (index) {
                  _onNavItemTap(context, index);
                  Navigator.pop(context);
                },
                onLogout: () {
                  Navigator.pop(context);
                  context.go('/admin/login');
                },
                isAdmin: isAdmin,
              ),
            )
          : null,
    );
  }
}

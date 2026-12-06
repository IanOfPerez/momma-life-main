import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/mobile/screens/auth/change_password/change_password_screen.dart';
import 'package:mommolife/mobile/screens/home/home_screen.dart';
import 'package:mommolife/mobile/screens/mother/mother_screen.dart';
import 'package:mommolife/mobile/screens/appointments/appointment_screen.dart';
import 'package:mommolife/mobile/screens/chat/chat_screen.dart';
import 'package:mommolife/mobile/screens/library/library_screen.dart';
import 'package:mommolife/mobile/screens/planning/planning_screen.dart';

class MobileLayout extends ConsumerStatefulWidget {
  const MobileLayout({super.key});

  @override
  ConsumerState<MobileLayout> createState() => _MobileLayoutState();
}

class _MobileLayoutState extends ConsumerState<MobileLayout> {
  int _currentIndex = 2;

  void _goToAppointments() {
    setState(() => _currentIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    if (user != null && user.mustChangePassword) {
      return const ChangePasswordScreen();
    }
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.warmBrown,
        title: Text(
          _titles[_currentIndex],
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          const MotherScreen(),
          const AppointmentScreen(),
          HomeScreen(onGoToAppointments: _goToAppointments),
          const ChatScreen(),
          const LibraryScreen(),
          const PlanningScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          border: const Border(
            top: BorderSide(color: AppColors.blush),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                Expanded(
                    child: _navItem(0, Icons.person_outline, 'Mother')),
                Expanded(
                    child: _navItem(
                        1, Icons.calendar_today_outlined, 'Appointment')),
                Expanded(
                    child: _navItem(2, Icons.home_outlined, 'Home',
                        isHome: true)),
                Expanded(child: _navItem(3, Icons.chat_bubble_outline, 'Chat')),
                Expanded(
                    child: _navItem(4, Icons.menu_book_outlined, 'Library')),
                Expanded(
                    child: _navItem(
                        5, Icons.family_restroom_outlined, 'Planning')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _titles = [
    'Mother',
    'Appointment',
    'Home',
    'Chat',
    'Library',
    'Planning',
  ];

  Widget _navItem(int index, IconData icon, String label, {bool isHome = false}) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: isHome && isActive
                ? BoxDecoration(
                    color: AppColors.blush,
                    borderRadius: BorderRadius.circular(10),
                  )
                : null,
            child: Icon(
              icon,
              color: isActive ? AppColors.primary : Colors.grey,
              size: 22,
              weight: isActive ? 2.5 : 1.8,
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            width: double.infinity,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 8.5,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive ? AppColors.primary : Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

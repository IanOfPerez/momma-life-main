import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/core/theme/app_text_styles.dart';
import 'package:mommolife/mobile/screens/appointments/book_appointment_screen.dart';
import 'package:mommolife/mobile/screens/events/event_detail_screen.dart';

class PlanningScreen extends StatelessWidget {
  const PlanningScreen({super.key});

  static const _registeredEvents = [
    _StaticEvent(
      id: 'reg-1',
      title: 'Postpartum Wellness & Future Planning',
      date: 'Monday, Feb 3',
      time: '7:00 PM',
      location: 'Online',
      type: 'online',
      description:
          'Learn about postpartum recovery, mental health, and planning for your family\'s future with expert guidance.',
      spotsLeft: 38,
      capacity: 50,
    ),
  ];

  static const _upcomingEvents = [
    _StaticEvent(
      id: 'up-1',
      title: 'Healthy Spacing & Family Consulting',
      date: 'Wednesday, Feb 10',
      time: '10:00 AM',
      location: 'Clinic - Room 3',
      type: 'clinic',
      description:
          'A session on birth spacing options, fertility awareness, and family planning consultations.',
      spotsLeft: 22,
      capacity: 30,
    ),
    _StaticEvent(
      id: 'up-2',
      title: 'Baby Nutrition & Breastfeeding 101',
      date: 'Monday, Feb 17',
      time: '2:00 PM',
      location: 'Online',
      type: 'online',
      description:
          'Covers exclusive breastfeeding, introducing solids, and nutrition tips for the first year.',
      spotsLeft: 75,
      capacity: 100,
    ),
    _StaticEvent(
      id: 'up-3',
      title: 'Prenatal Yoga & Meditation',
      date: 'Saturday, Feb 22',
      time: '9:00 AM',
      location: 'Clinic - Wellness Room',
      type: 'clinic',
      description:
          'A gentle yoga and meditation session designed for expectant mothers at any trimester.',
      spotsLeft: 5,
      capacity: 20,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildReferral(context),
          const SizedBox(height: 16),
          if (_registeredEvents.isNotEmpty) ...[
            _buildSectionTitle('My Registered Seminars'),
            const SizedBox(height: 10),
            ..._registeredEvents.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _seminarCard(context, event: e, registered: true),
                )),
            const SizedBox(height: 16),
          ],
          _buildSectionTitle('Upcoming Seminars'),
          const SizedBox(height: 10),
          ..._upcomingEvents.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _seminarCard(context, event: e, registered: false),
              )),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: AppTextStyles.body(
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildReferral(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF007AFF),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Midwife Referral: Your midwife has recommended a follow-up with a Family Planning Specialist.',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Colors.white,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const BookAppointmentScreen(),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Text(
              'Book Consultation',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _seminarCard(
    BuildContext context, {
    required _StaticEvent event,
    required bool registered,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EventDetailScreen(
              title: event.title,
              date: event.date,
              time: event.time,
              location: event.location,
              type: event.type,
              description: event.description,
              spotsLeft: event.spotsLeft,
              capacity: event.capacity,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: registered ? AppColors.primary : AppColors.blush,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: event.type == 'online'
                        ? const Color(0xFFC5D5E4)
                        : const Color(0xFFE8B4B4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    event.type == 'online'
                        ? Icons.laptop_mac
                        : Icons.groups_outlined,
                    color: AppColors.warmBrown,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    event.title,
                    style: AppTextStyles.body(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.access_time, size: 12, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Text(
                  event.time,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.circle, size: 4, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Text(
                  event.location,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${event.date}  •  ${event.spotsLeft} spots left',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: registered ? Colors.grey[200] : AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    registered ? 'View Details' : 'Register',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: registered
                          ? AppColors.textPrimary
                          : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StaticEvent {
  final String id;
  final String title;
  final String date;
  final String time;
  final String location;
  final String type;
  final String description;
  final int spotsLeft;
  final int capacity;

  const _StaticEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.time,
    required this.location,
    required this.type,
    required this.description,
    required this.spotsLeft,
    required this.capacity,
  });
}

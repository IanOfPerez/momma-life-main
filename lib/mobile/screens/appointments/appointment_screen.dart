import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/core/theme/app_text_styles.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/mobile/screens/appointments/book_appointment_screen.dart';
import 'package:mommolife/mobile/widgets/status_badge.dart';

class AppointmentScreen extends ConsumerStatefulWidget {
  const AppointmentScreen({super.key});

  @override
  ConsumerState<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends ConsumerState<AppointmentScreen> {
  late DateTime _visibleMonth;
  bool showPast = false;

  @override
  void initState() {
    super.initState();
    _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  }

  @override
  Widget build(BuildContext context) {
    final patientId = ref.watch(mobilePatientIdProvider);
    final apptsAsync = ref.watch(patientAppointmentsProvider(patientId));
    final appointments = apptsAsync.valueOrNull ?? const <Appointment>[];
    final upcoming = appointments.where((a) => a.isUpcoming).toList();
    final past = appointments.where((a) => !a.isUpcoming).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildCalendar(appointments),
          const SizedBox(height: 12),
          _buildBookButton(patientId),
          const SizedBox(height: 16),
          _buildUpcoming(upcoming),
          const SizedBox(height: 16),
          _buildPast(past),
        ],
      ),
    );
  }

  Widget _buildCalendar(List<Appointment> appointments) {
    final monthDays = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0)
        .day;
    final firstWeekday = DateTime(_visibleMonth.year, _visibleMonth.month, 1)
        .weekday; // 1=Mon
    final leading = (firstWeekday % 7); // leading blanks in Sun-first calendar
    final apptDays = appointments
        .where((a) =>
            a.startAt.year == _visibleMonth.year &&
            a.startAt.month == _visibleMonth.month)
        .map((a) => a.startAt.day)
        .toSet();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() => _visibleMonth = DateTime(
                    _visibleMonth.year, _visibleMonth.month - 1)),
                icon: const Icon(Icons.chevron_left, color: Color(0xFF8C5252)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.dustyRose),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  DateFormat('MMMM yyyy').format(_visibleMonth),
                  style: AppTextStyles.body(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _visibleMonth = DateTime(
                    _visibleMonth.year, _visibleMonth.month + 1)),
                icon:
                    const Icon(Icons.chevron_right, color: Color(0xFF8C5252)),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
                .map((d) => Text(
                      d,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF8C5252),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
            ),
            itemCount: leading + monthDays,
            itemBuilder: (context, index) {
              final day = index < leading ? null : index - leading + 1;
              if (day == null) return const SizedBox.shrink();
              final now = DateTime.now();
              final isToday = day == now.day &&
                  _visibleMonth.month == now.month &&
                  _visibleMonth.year == now.year;
              final cellDate = DateTime(_visibleMonth.year, _visibleMonth.month, day);
              final isPast = cellDate.isBefore(DateTime(now.year, now.month, now.day));
              final hasAppt = apptDays.contains(day);
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: isToday
                          ? BoxDecoration(
                              color: AppColors.warmBrown,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.warmBrown
                                      .withValues(alpha: 0.4),
                                  blurRadius: 6,
                                ),
                              ],
                            )
                          : null,
                      child: Center(
                        child: Text(
                          '$day',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isToday ? FontWeight.bold : FontWeight.w500,
                            color: isToday
                                ? Colors.white
                                : isPast
                                    ? Colors.grey[300]
                                    : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    if (hasAppt)
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: AppColors.coral,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBookButton(String patientId) {
    return Center(
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const BookAppointmentScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add, size: 16),
        label: Text(
          'Book Appointment',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.coral,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(50),
          ),
          elevation: 4,
        ),
      ),
    );
  }

  void _openAppointment(Appointment appointment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AppointmentSheet(
        appointment: appointment,
        onReschedule: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookAppointmentScreen(
                editAppointment: appointment,
              ),
            ),
          );
        },
        onCancel: () => _cancelAppointment(appointment),
      ),
    );
  }

  Future<void> _cancelAppointment(Appointment appointment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel appointment?'),
        content: const Text(
            'Are you sure you want to cancel this appointment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel appointment'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref
        .read(appointmentsRepositoryProvider)
        .cancelAppointment(
          appointmentId: appointment.id,
          patientId: appointment.patientId,
          reason: 'Cancelled by patient',
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Appointment cancelled')),
    );
  }

  Widget _buildUpcoming(List<Appointment> appointments) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            'Upcoming Appointments',
            style: AppTextStyles.body(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (appointments.isEmpty)
          _emptyState('No upcoming appointments yet')
        else
          ...appointments.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _appointmentCard(a),
            ),
          ),
      ],
    );
  }

  Widget _emptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
            fontSize: 13, color: AppColors.textMuted),
      ),
    );
  }

  Widget _appointmentCard(Appointment appointment) {
    final statusType = switch (appointment.status) {
      'Confirmed' => StatusType.confirmed,
      'Completed' => StatusType.completed,
      _ => StatusType.pending,
    };
    return InkWell(
      onTap: () => _openAppointment(appointment),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${DateFormat('MMM d, yyyy').format(appointment.startAt)}  '
                  '${DateFormat('hh:mm a').format(appointment.startAt)}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.more_vert, color: Colors.grey, size: 18),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              appointment.service,
              style: AppTextStyles.body(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              appointment.mode,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: StatusBadge(status: statusType),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPast(List<Appointment> appointments) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => showPast = !showPast),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Past Appointments (${appointments.length})',
                    style: AppTextStyles.body(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Icon(
                    showPast
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: const Color(0xFF8C5252),
                  ),
                ],
              ),
            ),
          ),
          if (showPast) ...[
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: appointments.isEmpty
                    ? [_emptyState('No past appointments')]
                    : appointments
                        .map((a) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _pastAppointment(a),
                            ))
                        .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pastAppointment(Appointment appointment) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.dustyRose),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appointment.service,
                  style: AppTextStyles.body(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  DateFormat('MMM d, yyyy').format(appointment.startAt),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              appointment.status,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF059669),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppointmentSheet extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onReschedule;
  final VoidCallback onCancel;

  const _AppointmentSheet({
    required this.appointment,
    required this.onReschedule,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.dustyRose,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              appointment.service,
              style: AppTextStyles.body(
                  fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              '${DateFormat('EEEE, MMMM d').format(appointment.startAt)} at '
              '${DateFormat('hh:mm a').format(appointment.startAt)}',
              style: GoogleFonts.inter(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            _sheetRow(Icons.videocam_outlined, 'Mode', appointment.mode),
            const SizedBox(height: 8),
            _sheetRow(Icons.flag_outlined, 'Status', appointment.status),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onReschedule,
                    icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                    label: Text('Reschedule',
                        style: GoogleFonts.inter(
                            fontSize: 13, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.coral,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(50)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextButton(
                    onPressed: onCancel,
                    child: Text('Cancel Appointment',
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFB25A4E))),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          '$label:  $value',
          style: GoogleFonts.inter(fontSize: 13, color: AppColors.textPrimary),
        ),
      ],
    );
  }
}

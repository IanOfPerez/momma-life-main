import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/web/screens/patients/patients_screen.dart';

class AppointmentDetailScreen extends ConsumerWidget {
  final String patientId;
  final String appointmentId;

  const AppointmentDetailScreen({
    super.key,
    required this.patientId,
    required this.appointmentId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apptsAsync = ref.watch(patientAppointmentsProvider(patientId));
    final appointment = apptsAsync.valueOrNull
        ?.where((a) => a.id == appointmentId)
        .firstOrNull;
    if (appointment == null) {
      return _buildNotFound(context);
    }
    final real = ref
        .watch(patientsProvider)
        .valueOrNull
        ?.where((p) => p.id == patientId)
        .firstOrNull;
    final patient = real != null
        ? patientDataFromPatient(real)
        : patientsList.firstWhere(
            (p) => p.id == patientId,
            orElse: () => patientsList.first,
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBackNav(context),
          const SizedBox(height: 16),
          Text(
            'Appointment Details',
            style: GoogleFonts.fredoka(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: AdminColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${patient.name} · #ID ${patient.id}',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFFCC8E81),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AdminColors.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF0D6D0).withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_month,
                        size: 17, color: AdminColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Appointment Information',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF5C312C),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _detailTile(
                  icon: Icons.schedule,
                  label: 'Date & Time',
                  value: '${DateFormat('dd MMM yyyy').format(appointment.startAt)}'
                      ' - ${DateFormat('hh:mm a').format(appointment.startAt)}',
                ),
                _detailTile(
                  icon: Icons.videocam_outlined,
                  label: 'Mode',
                  value: appointment.mode,
                ),
                _detailTile(
                  icon: Icons.flag_outlined,
                  label: 'Status',
                  value: appointment.status,
                ),
                if (appointment.reason != null &&
                    appointment.reason!.isNotEmpty)
                  _detailTile(
                    icon: Icons.info_outline,
                    label: 'Cancellation Reason',
                    value: appointment.reason!,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () => context.go(
                    '/admin/patients/$patientId/appointment/$appointmentId/edit'),
                icon: const Icon(Icons.edit, size: 16),
                label: Text('Edit Appointment',
                    style: GoogleFonts.nunito(
                        fontSize: 13, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(width: 12),
              TextButton(
                onPressed: () => context.go('/admin/patients/$patientId'),
                child: Text('Back to Patient',
                    style: GoogleFonts.nunito(
                        fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackNav(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/admin/patients/$patientId'),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chevron_left, size: 20, color: AdminColors.primary),
            const SizedBox(width: 4),
            Text(
              'Patient Details',
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AdminColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotFound(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.go('/admin/patients/$patientId'),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.chevron_left,
                    size: 20, color: AdminColors.primary),
                const SizedBox(width: 4),
                Text('Back',
                    style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.primary)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Icon(Icons.event_busy, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text('Appointment not found',
              style: GoogleFonts.nunito(fontSize: 16, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _detailTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF6F3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF6E7E2)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFFF0D6D0).withValues(alpha: 0.6)),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFFA3544A)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: const Color(0xFFCC8E81),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF5C312C),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
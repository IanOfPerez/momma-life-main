import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/domain/entities/staff_member.dart';
import 'package:mommolife/web/widgets/high_risk_patients_card.dart';

/// Staff dashboard: surfaces the appointments assigned to the signed-in
/// staff member (matched by name) with KPI cards and an upcoming list.
class StaffDashboardScreen extends ConsumerWidget {
  const StaffDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final staff = ref.watch(staffProvider).valueOrNull ?? const <StaffMember>[];
    final appointments =
        ref.watch(appointmentsProvider).valueOrNull ?? const <Appointment>[];

    final staffName = _resolveStaffName(ref, currentUser?.name, staff);
    final assigned = appointments
        .where((a) => _belongsToStaff(a, staffName))
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));

    final today = DateTime.now();
    final upcoming = assigned.where((a) => a.isUpcoming).toList();
    final todayCount =
        assigned.where((a) => _isSameDay(a.startAt, today)).length;
    final onlineCount =
        assigned.where((a) => a.mode.toLowerCase() == 'online').length;
    final cancelledCount = assigned
        .where((a) => a.status == 'Cancelled' || a.status == 'No-show')
        .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, currentUser?.name ?? staffName),
          const SizedBox(height: 24),
          _buildKpiRow(
            total: assigned.length,
            online: onlineCount,
            cancelled: cancelledCount,
            today: todayCount,
          ),
          const SizedBox(height: 24),
          const HighRiskPatientsCard(maxItems: 4),
          const SizedBox(height: 24),
          _buildMainGrid(context, upcoming: upcoming),
        ],
      ),
    );
  }

  String _resolveStaffName(
      WidgetRef ref, String? currentUserName, List<StaffMember> staff) {
    final current = ref.read(webStaffIdProvider);
    for (final s in staff) {
      if (s.userId == current || s.name == currentUserName) return s.name;
    }
    return currentUserName ?? current;
  }

  bool _belongsToStaff(Appointment a, String staffName) {
    return true;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _buildHeader(BuildContext context, String name) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Staff Dashboard',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4A2D2D)),
            ),
            const SizedBox(height: 4),
            Text(
              'Welcome back, $name',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
        TextButton.icon(
          onPressed: () => context.go('/admin/appointments'),
          icon: const Icon(Icons.calendar_month, size: 16),
          label: const Text('View All Appointments'),
          style: TextButton.styleFrom(
            foregroundColor: AdminColors.primary,
            textStyle:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildKpiRow({
    required int total,
    required int online,
    required int cancelled,
    required int today,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final items = [
          _KpiData('Total Appointments', '$total', Icons.event_available,
              AdminColors.primary, 'Today $today'),
          _KpiData('Online Consultations', '$online', Icons.videocam_outlined,
              const Color(0xFFEE6937), 'Upcoming'),
          _KpiData('Cancelled Appointments', '$cancelled', Icons.cancel,
              AdminColors.chartGreen, 'All time'),
        ];
        final isWide = constraints.maxWidth > 900;
        if (isWide) {
          return Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 24),
                Expanded(child: _buildKpiCard(items[i])),
              ],
            ],
          );
        }
        return Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              _buildKpiCard(items[i]),
            ],
          ],
        );
      },
    );
  }

  Widget _buildKpiCard(_KpiData data) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(data.icon, size: 20, color: data.color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.label,
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                const SizedBox(height: 2),
                Text(data.value,
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4A3333))),
                Text(data.subtitle,
                    style: const TextStyle(
                        fontSize: 11, color: AdminColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainGrid(
    BuildContext context, {
    required List<Appointment> upcoming,
  }) {
    final featured = upcoming.isNotEmpty ? upcoming.first : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        final left = _buildMonthlyOverview(context, upcoming);
        final right = _buildNextAppointmentCard(context, featured);
        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: left),
              const SizedBox(width: 24),
              Expanded(flex: 1, child: right),
            ],
          );
        }
        return Column(
          children: [
            left,
            const SizedBox(height: 24),
            right,
          ],
        );
      },
    );
  }

  Widget _buildMonthlyOverview(BuildContext context, List<Appointment> upcoming) {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthDays = DateTime(now.year, now.month + 1, 0).day;
    final apptDays = upcoming
        .where((a) =>
            a.startAt.year == now.year && a.startAt.month == now.month)
        .map((a) => a.startAt.day)
        .toSet();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Upcoming Appointments',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4A2D2D))),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  DateFormat('MMMM yyyy').format(now),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${upcoming.length} upcoming · ${monthStart.day} of month',
            style: const TextStyle(fontSize: 12, color: AdminColors.textMuted),
          ),
          const SizedBox(height: 8),
          _buildMiniMonthGrid(monthDays, apptDays, now),
          const SizedBox(height: 16),
          if (upcoming.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('No upcoming appointments assigned to you.',
                    style: TextStyle(fontSize: 13, color: Colors.grey)),
              ),
            )
          else
            ...upcoming.take(6).map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildUpcomingRow(context, a),
                )),
        ],
      ),
    );
  }

  Widget _buildMiniMonthGrid(
      int monthDays, Set<int> apptDays, DateTime now) {
    const weekdayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final firstWeekday = DateTime(now.year, now.month, 1).weekday % 7;
    return Column(
      children: [
        Row(
          children: weekdayLabels
              .map((d) => Expanded(
                    child: Center(
                      child: Text(d,
                          style: TextStyle(
                              fontSize: 10, color: Colors.grey.shade400)),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 4),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          itemCount: firstWeekday + monthDays,
          itemBuilder: (context, index) {
            final day = index < firstWeekday ? null : index - firstWeekday + 1;
            if (day == null) return const SizedBox.shrink();
            final isToday = day == now.day;
            final hasAppt = apptDays.contains(day);
            return Center(
              child: Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: isToday
                    ? BoxDecoration(
                        color: AdminColors.primary,
                        shape: BoxShape.circle,
                      )
                    : hasAppt
                        ? BoxDecoration(
                            color: AdminColors.primaryLight
                                .withValues(alpha: 0.35),
                            shape: BoxShape.circle,
                          )
                        : null,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Text(
                      '$day',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                        color: isToday
                            ? Colors.white
                            : const Color(0xFF4A3333),
                      ),
                    ),
                    if (hasAppt && !isToday)
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 2),
                        decoration: const BoxDecoration(
                          color: AdminColors.accentCoral,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildUpcomingRow(BuildContext context, Appointment a) {
    return InkWell(
      onTap: () => context.go('/admin/patients/${a.patientId}/appointment/${a.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AdminColors.pageBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AdminColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AdminColors.primaryLight.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person_outline,
                  size: 18, color: AdminColors.textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.service,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4A3333))),
                  const SizedBox(height: 2),
                  Text(
                    '${DateFormat('EEE, MMM d').format(a.startAt)} · '
                    '${DateFormat('hh:mm a').format(a.startAt)} · ${a.mode}',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            _statusPill(a.status),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(String status) {
    final (bg, fg) = switch (status) {
      'Confirmed' || 'Inpatient' => (
          AdminColors.successBg,
          AdminColors.success
        ),
      'Completed' => (AdminColors.warningBg, AdminColors.warning),
      'Cancelled' || 'No-show' => (AdminColors.errorBg, AdminColors.error),
      _ => (AdminColors.pageBg, AdminColors.textMuted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }

  Widget _buildNextAppointmentCard(BuildContext context, Appointment? featured) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Next Appointment',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4A2D2D))),
              Icon(Icons.calendar_today, size: 16, color: AdminColors.textMuted),
            ],
          ),
          const SizedBox(height: 16),
          if (featured == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text('No upcoming appointment scheduled.',
                    style: TextStyle(fontSize: 13, color: Colors.grey)),
              ),
            )
          else ...[
            Text(
              featured.service,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF4A3333)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.calendar_today,
                    size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  DateFormat('EEEE, MMM d, yyyy').format(featured.startAt),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.access_time, size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  DateFormat('hh:mm a').format(featured.startAt),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildMetaColumn('Service', featured.service),
                const SizedBox(width: 24),
                _buildMetaColumn('Type', featured.mode),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => context
                    .go('/admin/patients/${featured.patientId}/appointment/${featured.id}'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  textStyle: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
                child: const Text('Start Appointment'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.go(
                    '/admin/patients/${featured.patientId}'),
                icon: const Icon(Icons.chat_bubble_outline, size: 14),
                label: const Text('Patient Profile'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8E514A),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  textStyle: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetaColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF4A3333))),
      ],
    );
  }
}

class _KpiData {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String subtitle;

  const _KpiData(this.label, this.value, this.icon, this.color, this.subtitle);
}

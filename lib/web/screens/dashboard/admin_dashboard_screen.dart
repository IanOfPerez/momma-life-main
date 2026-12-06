import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/entities/vital_log.dart';
import 'package:mommolife/domain/repositories/vitals_repository.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  DateTime _calendarMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  int _selectedCalendarDay = DateTime.now().day;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final appointments = _dateSanitized(
        ref.watch(appointmentsProvider).valueOrNull ?? const <Appointment>[]);
    final patients =
        ref.watch(patientsProvider).valueOrNull ?? const <Patient>[];

    final upcoming = appointments.where((a) => a.isUpcoming).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    final highRisk = ref.watch(highRiskPatientsProvider).valueOrNull ??
        const <HighRiskPatient>[];
    final staff = ref.watch(staffProvider).valueOrNull ?? const [];
    final activePregnancies =
        patients.where((p) => p.currentPregnancyId != null).length;
    final availableStaff = staff.where((s) => s.active).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          _buildKpiRow(
            totalPatients: patients.length,
            activePregnancies: activePregnancies,
            highRisk: highRisk.length,
            availableStaff: availableStaff,
          ),
          const SizedBox(height: 24),
          _buildMainGrid(
            appointments: appointments,
            patients: patients,
            upcoming: upcoming,
            now: now,
          ),
        ],
      ),
    );
  }

  /// Rebuilds every appointment with a canonical dart:core [DateTime], so a
  /// malformed web-interop date can never crash the `.year`/`DateFormat`
  /// reads below. Rows with unusable dates are dropped.
  List<Appointment> _dateSanitized(List<Appointment> appointments) {
    final result = <Appointment>[];
    for (final a in appointments) {
      try {
        final rebuilt = DateTime.fromMillisecondsSinceEpoch(
          a.startAt.millisecondsSinceEpoch,
          isUtc: a.startAt.isUtc,
        );
        result.add(identical(rebuilt, a.startAt) || rebuilt == a.startAt
            ? a
            : a.copyWith(startAt: rebuilt));
      } catch (_) {
        // Skip appointments whose date can't be evaluated.
      }
    }
    return result;
  }

  void _previousMonth() {
    setState(() {
      _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month - 1, 1);
      _selectedCalendarDay = 1;
    });
  }

  void _nextMonth() {
    setState(() {
      _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 1);
      _selectedCalendarDay = 1;
    });
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Admin Dashboard',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Color(0xFF4A2D2D)),
        ),
        Row(
          children: [
           
           
          ],
        ),
      ],
    );
  }

  Widget _buildKpiRow({
    required int totalPatients,
    required int activePregnancies,
    required int highRisk,
    required int availableStaff,
  }) {
    final items = [
      _KpiData('Total Patients', '$totalPatients', Icons.people_outline,
          AdminColors.primary),
      _KpiData('Active Pregnancies', '$activePregnancies',
          Icons.pregnant_woman_outlined, const Color(0xFF3B82F6)),
      _KpiData('High-Risk Pregnancies', '$highRisk',
          Icons.warning_amber_rounded, const Color(0xFFBE123C)),
      _KpiData('Available Staff', '$availableStaff', Icons.badge_outlined,
          const Color(0xFF10B981)),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 1000
            ? 4
            : constraints.maxWidth > 600
                ? 2
                : 1;
        final width =
            (constraints.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items
              .map((item) => SizedBox(
                    width: width,
                    child: _buildKpiCard(item),
                  ))
              .toList(),
        );
      },
    );
  }

  Widget _buildKpiCard(_KpiData data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(data.icon, size: 20, color: data.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.label,
                  style: TextStyle(
                      fontSize: 11, color: Colors.grey.shade600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  data.value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4A3333),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainGrid({
    required List<Appointment> appointments,
    required List<Patient> patients,
    required List<Appointment> upcoming,
    required DateTime now,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        final left = _buildLeftColumn(
          appointments: appointments,
          patients: patients,
          now: now,
        );
        final right = _buildRightColumn(
          appointments: appointments,
          patients: patients,
          upcoming: upcoming,
          now: now,
        );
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

  Widget _buildLeftColumn({
    required List<Appointment> appointments,
    required List<Patient> patients,
    required DateTime now,
  }) {
    return Column(
      children: [
        _buildAppointmentStatistics(appointments: appointments, now: now),
        const SizedBox(height: 24),
        _buildHighRiskCard(),
        const SizedBox(height: 24),
        _buildAvailabilityAndServices(appointments: appointments, now: now),
      ],
    );
  }

  Widget _buildRightColumn({
    required List<Appointment> appointments,
    required List<Patient> patients,
    required List<Appointment> upcoming,
    required DateTime now,
  }) {
    return Column(
      children: [
        _buildCalendarCard(
          appointments: appointments,
          patients: patients,
          now: now,
        ),
        const SizedBox(height: 24),
        _buildUpcomingCard(upcoming: upcoming, patients: patients),
      ],
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: child,
    );
  }

  // --- Appointment Statistics ---
  Widget _buildAppointmentStatistics({
    required List<Appointment> appointments,
    required DateTime now,
  }) {
    final monthAppts =
        appointments.where((a) => _isSameMonth(a.startAt, now)).toList();
    final total = monthAppts.length;
    final scheduled = monthAppts
        .where((a) => a.status == 'Schedule' || a.status == 'Confirmed')
        .length;
    final completed =
        monthAppts.where((a) => a.status == 'Completed').length;
    final cancelled = monthAppts
        .where((a) => a.status == 'Cancelled' || a.status == 'No-show')
        .length;

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text('Appointment Statistics',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF4A2D2D)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8)),
                child: Text(DateFormat('MMMM yyyy').format(now), style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildStatPills(
            total: total,
            scheduled: scheduled,
            completed: completed,
            cancelled: cancelled,
          ),
          const SizedBox(height: 24),
          _buildStackedBarChart(appointments: appointments, now: now),
        ],
      ),
    );
  }

  Widget _buildStatPills({
    required int total,
    required int scheduled,
    required int completed,
    required int cancelled,
  }) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _buildStatPill(label: 'All Appointments', value: '$total', dotColor: Colors.grey.shade600),
        _buildStatPill(label: 'Scheduled', value: '$scheduled', dotColor: Colors.purple),
        _buildStatPill(label: 'Completed', value: '$completed', dotColor: Colors.green),
        _buildStatPill(label: 'Cancelled', value: '$cancelled', dotColor: Colors.red),
      ],
    );
  }

  Widget _buildStatPill({required String label, required String value, required Color dotColor}) {
    return Container(
      width: 150,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AdminColors.pageBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF4A3333))),
        ],
      ),
    );
  }

  Widget _buildStackedBarChart({
    required List<Appointment> appointments,
    required DateTime now,
  }) {
    final yearAppts =
        appointments.where((a) => a.startAt.year == now.year).toList();
    final monthly = List.generate(12, (i) {
      final monthAppts = yearAppts.where((a) => a.startAt.month == i + 1);
      final completed =
          monthAppts.where((a) => a.status == 'Completed').length;
      final scheduled = monthAppts
          .where((a) => a.status == 'Schedule' || a.status == 'Confirmed')
          .length;
      final cancelled = monthAppts
          .where((a) => a.status == 'Cancelled' || a.status == 'No-show')
          .length;
      return (completed: completed, scheduled: scheduled, cancelled: cancelled);
    });

    var peak = 0;
    for (final m in monthly) {
      final sum = m.completed + m.scheduled + m.cancelled;
      if (sum > peak) peak = sum;
    }
    final maxY = peak < 10 ? 10 : ((peak + 9) ~/ 10) * 10;

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY.toDouble(),
          barTouchData: BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                  if (value.toInt() < months.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(months[value.toInt()], style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  if (value == 0) return const SizedBox.shrink();
                  return Text(
                    _formatAxisValue(value),
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade100, strokeWidth: 1, dashArray: [4, 4]),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(12, (i) {
            final m = monthly[i];
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(toY: m.completed.toDouble(), color: AdminColors.chartGreen, width: 14, borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(3), bottomRight: Radius.circular(3))),
                BarChartRodData(toY: m.scheduled.toDouble(), color: AdminColors.chartBlue, width: 14),
                BarChartRodData(toY: m.cancelled.toDouble(), color: AdminColors.chartPurple, width: 14, borderRadius: const BorderRadius.only(topLeft: Radius.circular(3), topRight: Radius.circular(3))),
              ],
            );
          }),
        ),
      ),
    );
  }

  String _formatAxisValue(double value) {
    if (value >= 1000) {
      final k = (value / 1000).toStringAsFixed(1).replaceFirst('.0', '');
      return '${k}K';
    }
    return value.toInt().toString();
  }

  // --- High-Risk Patients ---
  Widget _buildHighRiskCard() {
    final patientsAsync = ref.watch(highRiskPatientsProvider);
    final patients = patientsAsync.valueOrNull ?? const <HighRiskPatient>[];
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('High-Risk Patients',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4A2D2D))),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: const Color(0xFFFFE4E6),
                    borderRadius: BorderRadius.circular(8)),
                child: Text(
                  '${patients.where((p) => p.riskLevel != RiskLevel.low).length} flagged',
                  style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFBE123C),
                      fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Patients whose latest vitals logged a medium or high risk level.',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          if (patients.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.pageBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.cardBorder),
              ),
              child: const Text('No flagged patients at the moment.',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            )
          else
            ...patients.take(4).map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => context.go('/admin/patients/${p.patientId}'),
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
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: p.riskLevel == RiskLevel.high
                                  ? const Color(0xFFFFE4E6)
                                  : const Color(0xFFFEF3C7),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.warning_amber_rounded,
                              size: 16,
                              color: p.riskLevel == RiskLevel.high
                                  ? const Color(0xFFBE123C)
                                  : const Color(0xFFB45309),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF4A3333)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '#ID ${p.patientId} · '
                                  'BP ${p.latestLog.bpSystolic}/${p.latestLog.bpDiastolic}',
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _riskPill(p.riskLevel),
                        ],
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  Widget _riskPill(RiskLevel level) {
    final (bg, fg, text) = switch (level) {
      RiskLevel.low => (const Color(0xFFD1FAE5), const Color(0xFF047857), 'Low'),
      RiskLevel.medium =>
        (const Color(0xFFFEF3C7), const Color(0xFFB45309), 'Moderate'),
      RiskLevel.high =>
        (const Color(0xFFFFE4E6), const Color(0xFFBE123C), 'High'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg)),
    );
  }

  // --- Availability & Services ---
  Widget _buildAvailabilityAndServices({
    required List<Appointment> appointments,
    required DateTime now,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 600;
        final availability = _buildAvailabilityCard();
        final services = _buildServicesCard(appointments: appointments, now: now);
        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: availability),
              const SizedBox(width: 24),
              Expanded(child: services),
            ],
          );
        }
        return Column(
          children: [
            availability,
            const SizedBox(height: 24),
            services,
          ],
        );
      },
    );
  }

  Widget _buildAvailabilityCard() {
    final schedule = [
      ('Mon', '11:00 PM - 12:30 PM'),
      ('Tue', '11:00 PM - 12:30 PM'),
      ('Wed', '11:00 PM - 12:30 PM'),
      ('Thu', '11:00 PM - 12:30 PM'),
      ('Fri', '11:00 PM - 12:30 PM'),
      ('Sat', '11:00 PM - 12:30 PM'),
      ('Sun', null),
    ];

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text('Availability',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF4A2D2D)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8)),
                child: const Text('Telewik Maternity Clinic', style: TextStyle(fontSize: 11, color: Colors.grey)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...schedule.map((s) => _buildScheduleRow(s.$1, s.$2)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey.shade700,
                side: BorderSide(color: AdminColors.cardBorder),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Edit Availability', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleRow(String day, String? hours) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(day, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.grey)),
          if (hours != null)
            Row(
              children: [
                Icon(Icons.access_time, size: 14, color: Colors.grey.shade400),
                const SizedBox(width: 6),
                Text(hours, style: TextStyle(fontSize: 12, color: Colors.grey.shade500, fontFamily: 'monospace')),
              ],
            )
          else
            Row(
              children: [
                Icon(Icons.close, size: 14, color: Colors.red.shade400),
                const SizedBox(width: 6),
                const Text('Closed', style: TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.w500)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildServicesCard({
    required List<Appointment> appointments,
    required DateTime now,
  }) {
    final serviceCounts = <String, int>{};
    for (final a in appointments) {
      if (!_isSameMonth(a.startAt, now)) continue;
      final key = a.service.isEmpty ? 'General Visit' : a.service;
      serviceCounts[key] = (serviceCounts[key] ?? 0) + 1;
    }
    final ranked = serviceCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = ranked.take(5).toList();
    final total = top.fold<int>(0, (acc, e) => acc + e.value);

    const palette = [
      Color(0xFFA855F7),
      Color(0xFF3B82F6),
      Color(0xFF6366F1),
      Color(0xFF10B981),
      Color(0xFFF59E0B),
    ];

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text('Top 5 Services',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF4A2D2D)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8)),
                child: Text(DateFormat('MMMM').format(now), style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (top.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.pageBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.cardBorder),
              ),
              child: const Text('No appointments recorded this month yet.',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            )
          else ...[
            SizedBox(
              height: 170,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 55,
                      sections: [
                        for (var i = 0; i < top.length; i++)
                          PieChartSectionData(
                            value: top[i].value.toDouble(),
                            color: palette[i % palette.length],
                            radius: 20,
                            title: '',
                          ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Total Services', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 2),
                      Text('$total', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF4A3333))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < top.length; i++)
                  _buildLegend(
                    color: palette[i % palette.length],
                    text: '${top[i].value} ${top[i].key}',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLegend({required Color color, required String text}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  // --- Calendar ---
  Widget _buildCalendarCard({
    required List<Appointment> appointments,
    required List<Patient> patients,
    required DateTime now,
  }) {
    final daysInMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    final selectedDay =
        _selectedCalendarDay > daysInMonth ? daysInMonth : _selectedCalendarDay;
    final selected =
        DateTime(_calendarMonth.year, _calendarMonth.month, selectedDay);
    final dayAppts = appointments
        .where((a) => _isSameDay(a.startAt, selected))
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text('Appointments',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF4A2D2D)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8)),
                child: Text(
                  '${dayAppts.length} on ${DateFormat('MMM d').format(selected)}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildCalendarHeader(),
          const SizedBox(height: 12),
          _buildCalendarGrid(appointments),
          const SizedBox(height: 16),
          if (dayAppts.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.pageBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.cardBorder),
              ),
              child: const Text('No appointments on this day.',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            )
          else
            ...dayAppts.take(3).map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildCalendarAppointmentItem(
                      a, _patientName(patients, a.patientId)),
                )),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.go('/admin/appointments'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey.shade600,
                side: BorderSide(color: Colors.grey.shade200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('View All Appointments', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: _previousMonth,
          icon: const Icon(Icons.chevron_left, size: 18, color: Colors.grey),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        Text(DateFormat('MMMM yyyy').format(_calendarMonth),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF4A3333))),
        IconButton(
          onPressed: _nextMonth,
          icon: const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }

  Widget _buildCalendarGrid(List<Appointment> appointments) {
    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final firstWeekday =
        DateTime(_calendarMonth.year, _calendarMonth.month, 1).weekday % 7;
    final daysInMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    final rows = ((firstWeekday + daysInMonth) / 7).ceil();
    final appointmentDays = appointments
        .where((a) =>
            a.startAt.year == _calendarMonth.year &&
            a.startAt.month == _calendarMonth.month)
        .map((a) => a.startAt.day)
        .toSet();

    return Column(
      children: [
        Row(
          children: days.map((d) => Expanded(
            child: Center(
              child: Text(d, style: TextStyle(fontSize: 11, color: Colors.grey.shade400, fontWeight: FontWeight.w500)),
            ),
          )).toList(),
        ),
        const SizedBox(height: 4),
        ...List.generate(rows, (week) {
          return Row(
            children: List.generate(7, (day) {
              final index = week * 7 + day;
              final dayNum = index - firstWeekday + 1;
              final isCurrentMonth = dayNum >= 1 && dayNum <= daysInMonth;
              final isSelected = isCurrentMonth && dayNum == _selectedCalendarDay;
              final hasAppointment =
                  isCurrentMonth && appointmentDays.contains(dayNum);

              return Expanded(
                child: GestureDetector(
                  onTap: isCurrentMonth ? () => setState(() => _selectedCalendarDay = dayNum) : null,
                  child: Container(
                    height: 30,
                    margin: const EdgeInsets.all(2),
                    decoration: isSelected
                        ? BoxDecoration(color: AdminColors.primary, borderRadius: BorderRadius.circular(6))
                        : hasAppointment
                            ? BoxDecoration(
                                color: AdminColors.primaryLight.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(6),
                              )
                            : null,
                    child: Center(
                      child: Text(
                        isCurrentMonth ? '$dayNum' : '',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : isCurrentMonth
                                  ? const Color(0xFF4A3333)
                                  : Colors.grey.shade300,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        }),
      ],
    );
  }

  Widget _buildCalendarAppointmentItem(Appointment appointment, String patientName) {
    return InkWell(
      onTap: () => context.go(
          '/admin/patients/${appointment.patientId}/appointment/${appointment.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AdminColors.pageBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AdminColors.cardBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(appointment.service, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF4A3333)), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 12, color: Colors.grey.shade400),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$patientName · ${DateFormat('MMM d, hh:mm a').format(appointment.startAt)}',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildInitialsAvatar(patientName),
          ],
        ),
      ),
    );
  }

  Widget _buildInitialsAvatar(String name) {
    final initials = name
        .split(' ')
        .where((n) => n.isNotEmpty)
        .map((n) => n[0])
        .take(2)
        .join()
        .toUpperCase();
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AdminColors.primaryLight.withValues(alpha: 0.25),
        shape: BoxShape.circle,
      ),
      child: Text(initials,
          style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AdminColors.primaryDark)),
    );
  }

  // --- Upcoming Appointments ---
  Widget _buildUpcomingCard({
    required List<Appointment> upcoming,
    required List<Patient> patients,
  }) {
    final featured = upcoming.isNotEmpty ? upcoming.first : null;

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text('Upcoming Appointments',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF4A2D2D)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8)),
                child: Text('${upcoming.length} upcoming', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (featured == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.pageBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.cardBorder),
              ),
              child: const Text('No upcoming appointments scheduled.',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            )
          else ...[
            _buildUpcomingPatientRow(
                _patientRef(patients, featured.patientId), featured),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.pageBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(featured.service,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF4A3333))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade400),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(DateFormat('EEEE, MMM d, yyyy').format(featured.startAt),
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.access_time, size: 14, color: Colors.grey.shade400),
                      const SizedBox(width: 6),
                      Text(DateFormat('hh:mm a').format(featured.startAt),
                          style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildMetaColumn('Service', featured.service)),
                const SizedBox(width: 12),
                Expanded(child: _buildMetaColumn('Type', featured.mode)),
              ],
            ),
            const SizedBox(height: 16),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                child: const Text('Start Appointment'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.go('/admin/messages'),
                icon: const Icon(Icons.chat_bubble_outline, size: 14),
                label: const Text('Chat Now'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8E514A),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUpcomingPatientRow(Patient? patient, Appointment appointment) {
    final name = patient?.name ?? 'Patient ${appointment.patientId}';
    return Row(
      children: [
        _buildInitialsAvatar(name),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF4A3333)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              Text('#ID ${appointment.patientId}',
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetaColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF4A3333)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
      ],
    );
  }

  bool _isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _patientName(List<Patient> patients, String patientId) {
    for (final p in patients) {
      if (p.id == patientId) return p.name;
    }
    return 'Patient $patientId';
  }

  Patient? _patientRef(List<Patient> patients, String patientId) {
    for (final p in patients) {
      if (p.id == patientId) return p;
    }
    return null;
  }
}

class _KpiData {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiData(this.label, this.value, this.icon, this.color);
}

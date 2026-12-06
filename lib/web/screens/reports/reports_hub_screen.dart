import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/core/utils/age_utils.dart';
import 'package:mommolife/core/utils/download_helper.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/entities/vital_log.dart';
import 'package:mommolife/domain/repositories/vitals_repository.dart';
import 'package:mommolife/web/screens/reports/reports_screen.dart';
import 'package:mommolife/web/widgets/mommo_data_table.dart';

class ReportsHubScreen extends StatelessWidget {
  const ReportsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reports',
                  style: GoogleFonts.fredoka(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Appointment, patient, and transactions summaries.',
                  style: GoogleFonts.nunito(
                      fontSize: 13, color: AdminColors.textMuted),
                ),
                const SizedBox(height: 16),
                const TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AdminColors.primary,
                  unselectedLabelColor: AdminColors.textMuted,
                  indicatorColor: AdminColors.primary,
                  tabs: [
                    Tab(text: 'Appointments'),
                    Tab(text: 'Patients'),
                    Tab(text: 'Transactions'),
                  ],
                ),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _AppointmentReportTab(),
                _PatientReportTab(),
                ReportsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppointmentReportTab extends ConsumerStatefulWidget {
  const _AppointmentReportTab();

  @override
  ConsumerState<_AppointmentReportTab> createState() =>
      _AppointmentReportTabState();
}

class _AppointmentReportTabState
    extends ConsumerState<_AppointmentReportTab> {
  String _status = 'All';

  @override
  Widget build(BuildContext context) {
    final appointments =
        ref.watch(appointmentsProvider).valueOrNull ??
            const <Appointment>[];
    final patients =
        ref.watch(patientsProvider).valueOrNull ?? const <Patient>[];
    final names = {for (final p in patients) p.id: p.name};
    final filtered = _status == 'All'
        ? appointments
        : appointments.where((a) => a.status == _status).toList();
    filtered.sort((a, b) => b.startAt.compareTo(a.startAt));

    final completed =
        filtered.where((a) => a.status == 'Completed').length;
    final cancelled = filtered
        .where((a) => a.status == 'Cancelled' || a.status == 'No-show')
        .length;
    final upcoming = filtered.where((a) => a.isUpcoming).length;

    final rows = filtered.map((a) {
      return <String, dynamic>{
        'patient': names[a.patientId] ?? a.patientId,
        'date': DateFormat('dd MMM yyyy · hh:mm a').format(a.startAt),
        'service': a.service,
        'mode': a.mode,
        'status': a.status,
      };
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Appointment Report',
                  style: GoogleFonts.fredoka(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.textPrimary,
                  ),
                ),
              ),
              _statusDropdown(),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: rows.isEmpty ? null : () => _export(rows),
                icon: const Icon(Icons.download_outlined, size: 16),
                label: const Text('Export CSV'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _statWrap([
            _ReportStat('Total', '${filtered.length}', Icons.event_note,
                AdminColors.primary),
            _ReportStat('Completed', '$completed', Icons.check_circle_outline,
                const Color(0xFF10B981)),
            _ReportStat('Cancelled', '$cancelled', Icons.cancel_outlined,
                const Color(0xFFBE123C)),
            _ReportStat('Upcoming', '$upcoming', Icons.schedule,
                const Color(0xFF3B82F6)),
          ]),
          const SizedBox(height: 20),
          SizedBox(
            height: 520,
            child: MommoDataTable(
              showSearch: true,
              searchHint: 'Search appointments...',
              columns: const [
                MommoTableColumn(
                    label: 'Patient', sortKey: 'patient', flex: 3, sortable: true),
                MommoTableColumn(
                    label: 'Date & Time',
                    sortKey: 'date',
                    flex: 2,
                    sortable: true),
                MommoTableColumn(
                    label: 'Service', sortKey: 'service', flex: 3, sortable: true),
                MommoTableColumn(
                    label: 'Mode', sortKey: 'mode', flex: 1, sortable: true),
                MommoTableColumn(
                    label: 'Status', sortKey: 'status', flex: 1, sortable: true),
              ],
              rows: rows,
              emptyStateMessage: 'No appointments found',
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusDropdown() {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _status,
          style: GoogleFonts.nunito(
              fontSize: 12, color: AdminColors.textSecondary),
          items: const [
            DropdownMenuItem(value: 'All', child: Text('All statuses')),
            DropdownMenuItem(value: 'Schedule', child: Text('Scheduled')),
            DropdownMenuItem(value: 'Confirmed', child: Text('Confirmed')),
            DropdownMenuItem(value: 'Completed', child: Text('Completed')),
            DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
            DropdownMenuItem(value: 'No-show', child: Text('No-show')),
          ],
          onChanged: (v) => setState(() => _status = v ?? 'All'),
        ),
      ),
    );
  }

  void _export(List<Map<String, dynamic>> rows) {
    const headers = ['Patient', 'Date & Time', 'Service', 'Mode', 'Status'];
    final buffer = StringBuffer()..writeln(headers.join(','));
    for (final row in rows) {
      buffer.writeln(headers
          .map((h) => _csv(row[h.toLowerCase().split(' ').first] ?? ''))
          .join(','));
    }
    downloadFile(
      utf8.encode(buffer.toString()),
      'appointment_report.csv',
      'text/csv',
    );
  }
}

class _PatientReportTab extends ConsumerStatefulWidget {
  const _PatientReportTab();

  @override
  ConsumerState<_PatientReportTab> createState() => _PatientReportTabState();
}

class _PatientReportTabState extends ConsumerState<_PatientReportTab> {
  bool _onlyActive = false;

  @override
  Widget build(BuildContext context) {
    final patients =
        ref.watch(patientsProvider).valueOrNull ?? const <Patient>[];
    final appointments =
        ref.watch(appointmentsProvider).valueOrNull ??
            const <Appointment>[];
    final highRisk = ref.watch(highRiskPatientsProvider).valueOrNull ??
        const <HighRiskPatient>[];
    final riskById = {for (final p in highRisk) p.patientId: p.riskLevel};
    final bookedIds = appointments
        .where((a) => a.isUpcoming)
        .map((a) => a.patientId)
        .toSet();
    final returningIds = appointments
        .where((a) => a.status == 'Completed')
        .map((a) => a.patientId)
        .toSet();
    final active = patients.where((p) => p.currentPregnancyId != null).toList();
    final source = _onlyActive ? active : patients;

    final rows = source.map((p) {
      final risk = riskById[p.id] ??
          (p.riskLevel == 'high'
              ? RiskLevel.high
              : p.riskLevel == 'medium'
                  ? RiskLevel.medium
                  : RiskLevel.low);
      return <String, dynamic>{
        'patient': p.name,
        'age': ageFromDob(p.dob)?.toString() ?? '—',
        'edd': p.edd != null
            ? DateFormat('dd MMM yyyy').format(p.edd!)
            : '—',
        'risk': risk.name,
        'lastVisit': p.lastVisited != null
            ? DateFormat('dd MMM yyyy').format(p.lastVisited!)
            : '—',
        'status': p.currentPregnancyId != null ? 'Active' : 'Inactive',
      };
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Patient Report',
                  style: GoogleFonts.fredoka(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.textPrimary,
                  ),
                ),
              ),
              FilterChip(
                label: const Text('Active pregnancies only'),
                selected: _onlyActive,
                onSelected: (v) => setState(() => _onlyActive = v),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: rows.isEmpty ? null : () => _export(rows),
                icon: const Icon(Icons.download_outlined, size: 16),
                label: const Text('Export CSV'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _statWrap([
            _ReportStat('Total Patients', '${patients.length}',
                Icons.people_outline, AdminColors.primary),
            _ReportStat('Active Pregnancies', '${active.length}',
                Icons.pregnant_woman_outlined, const Color(0xFF3B82F6)),
            _ReportStat('Booked', '${bookedIds.length}',
                Icons.event_available_outlined, const Color(0xFF10B981)),
            _ReportStat('Returning', '${returningIds.length}',
                Icons.replay_outlined, const Color(0xFFB45309)),
          ]),
          const SizedBox(height: 20),
          SizedBox(
            height: 520,
            child: MommoDataTable(
              showSearch: true,
              searchHint: 'Search patients...',
              columns: const [
                MommoTableColumn(
                    label: 'Patient', sortKey: 'patient', flex: 3, sortable: true),
                MommoTableColumn(
                    label: 'Age', sortKey: 'age', flex: 1, sortable: true),
                MommoTableColumn(
                    label: 'EDD', sortKey: 'edd', flex: 2, sortable: true),
                MommoTableColumn(
                    label: 'Risk', sortKey: 'risk', flex: 1, sortable: true),
                MommoTableColumn(
                    label: 'Last Visit',
                    sortKey: 'lastVisit',
                    flex: 2,
                    sortable: true),
                MommoTableColumn(
                    label: 'Status', sortKey: 'status', flex: 1, sortable: true),
              ],
              rows: rows,
              emptyStateMessage: 'No patients found',
            ),
          ),
        ],
      ),
    );
  }

  void _export(List<Map<String, dynamic>> rows) {
    const headers = ['Patient', 'Age', 'EDD', 'Risk', 'Last Visit', 'Status'];
    final buffer = StringBuffer()..writeln(headers.join(','));
    for (final row in rows) {
      buffer.writeln(headers
          .map((h) => _csv(row[_key(h)] ?? ''))
          .join(','));
    }
    downloadFile(
      utf8.encode(buffer.toString()),
      'patient_report.csv',
      'text/csv',
    );
  }

  String _key(String header) {
    switch (header) {
      case 'Last Visit':
        return 'lastVisit';
      default:
        return header.toLowerCase();
    }
  }
}

Widget _statWrap(List<_ReportStat> stats) {
  return Wrap(
    spacing: 12,
    runSpacing: 12,
    children: stats
        .map((s) => Container(
              width: 200,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AdminColors.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AdminColors.cardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: s.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(s.icon, size: 18, color: s.color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.label,
                          style: GoogleFonts.nunito(
                              fontSize: 11, color: AdminColors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          s.value,
                          style: GoogleFonts.nunito(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AdminColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ))
        .toList(),
  );
}

class _ReportStat {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _ReportStat(this.label, this.value, this.icon, this.color);
}

String _csv(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(',') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}

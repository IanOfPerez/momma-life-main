import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/services/risk_assessment_service.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/core/utils/formatters.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/domain/entities/clinic_transaction.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/entities/symptom_entry.dart';
import 'package:mommolife/domain/entities/vital_log.dart';
import 'package:mommolife/web/screens/patients/patients_screen.dart';
import 'package:mommolife/web/widgets/mommo_data_table.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';
class PatientDetailScreen extends ConsumerStatefulWidget {
  final String patientId;
  const PatientDetailScreen({super.key, required this.patientId});
  @override
  ConsumerState<PatientDetailScreen> createState() =>
      _PatientDetailScreenState();
}
class _PatientDetailScreenState extends ConsumerState<PatientDetailScreen> {
  int _selectedTab = 0;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  PatientData get _patient {
    final firestorePatients =
        ref.read(patientsProvider).valueOrNull ?? const <Patient>[];
    final real = firestorePatients
        .where((p) => p.id == widget.patientId)
        .firstOrNull;
    if (real != null) return patientDataFromPatient(real);
    return patientsList.firstWhere(
      (p) => p.id == widget.patientId,
      orElse: () => patientsList.first,
    );
  }
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  DateTime? _parseDate(String datetime) {
    try {
      return _dateFormat.parse(datetime.split(' - ').first);
    } catch (_) {
      return null;
    }
  }
  List<Map<String, dynamic>> _transactionRowsFrom(
      List<ClinicTransaction> transactions) {
    return transactions.map((t) {
      return {
        'id': t.id,
        'datetime': DateFormat('dd MMM yyyy - hh:mm a').format(t.datetime),
        'description': t.description,
        'amount': Formatters.currency(t.totalAmount),
        'method': t.paymentMethod,
        'status': t.status,
        'reference': t.reference ?? '',
        'items': t.items,
        'amountPaid': t.amountPaid,
        'changeAmount': t.changeAmount,
      };
    }).toList();
  }
  List<Map<String, dynamic>> _appointmentRowsFrom(
      List<Appointment> appointments) {
    return appointments.map((a) {
      return {
        'id': a.id,
        'datetime': DateFormat('dd MMM yyyy - hh:mm a').format(a.startAt),
        'mode': a.mode,
        'status': a.status,
      };
    }).toList();
  }
  List<Map<String, dynamic>> _applyDateRange(List<Map<String, dynamic>> rows) {
    if (_rangeStart == null || _rangeEnd == null) {
      return rows;
    }
    final start = _rangeStart!;
    final end = _rangeEnd!;
    return rows.where((row) {
      final date = _parseDate(row['datetime'].toString());
      if (date == null) return true;
      return !date.isBefore(start) && !date.isAfter(end);
    }).toList();
  }
  Future<void> _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _rangeStart != null && _rangeEnd != null
          ? DateTimeRange(start: _rangeStart!, end: _rangeEnd!)
          : null,
      helpText: 'Filter by date range',
    );
    if (range != null) {
      setState(() {
        _rangeStart = range.start;
        _rangeEnd = range.end;
      });
    }
  }
  void _clearDateRange() {
    setState(() {
      _rangeStart = null;
      _rangeEnd = null;
    });
  }
  @override
  Widget build(BuildContext context) {
    final patientsAsync = ref.watch(patientsProvider);
    final real = patientsAsync.valueOrNull
        ?.where((p) => p.id == widget.patientId)
        .firstOrNull;
    final isMockId = patientsList.any((p) => p.id == widget.patientId);
    if (real == null && !isMockId) {
      if (patientsAsync.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Text(
          'Patient not found.',
          style: GoogleFonts.nunito(
            fontSize: 14,
            color: AdminColors.textMuted,
          ),
        ),
      );
    }
    final patient = real != null
        ? patientDataFromPatient(real)
        : patientsList.firstWhere(
            (p) => p.id == widget.patientId,
            orElse: () => patientsList.first,
          );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBackNav(context),
          const SizedBox(height: 16),
          _buildProfileCard(patient),
          const SizedBox(height: 24),
          _buildInfoSection(patient),
          const SizedBox(height: 24),
          _buildAppointmentsCard(),
        ],
      ),
    );
  }
  // ── Back navigation ───────────────────────────────────────
  Widget _buildBackNav(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/admin/patients'),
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
  // ── Patient profile card ──────────────────────────────────
  Widget _buildProfileCard(PatientData patient) {
    final info = _buildProfileInfo(patient);
    final actions = _buildProfileActions();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 760) {
            return Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 16),
                actions,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              info,
              const SizedBox(height: 16),
              actions,
            ],
          );
        },
      ),
    );
  }
  Widget _buildProfileInfo(PatientData patient) {
    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: Color(0xFFF8ECE9),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              patient.initials,
              style: GoogleFonts.nunito(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AdminColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '#ID ${patient.id}',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: const Color(0xFFCC8E81),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                patient.name,
                style: GoogleFonts.fredoka(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5C312C),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                patient.address.isNotEmpty ? patient.address : '—',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF88423A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _inlineIconText(
                      Icons.phone_rounded, 'Phone : ${patient.phone}'),
                  _inlineIconText(
                    Icons.calendar_today_rounded,
                    'Last Visited : '
                    '${patient.lastVisited.isNotEmpty ? patient.lastVisited : 'N/A'}',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
  Widget _buildProfileActions() {
    return Row(
      children: [
        _circleAction(Icons.phone_outlined),
        const SizedBox(width: 8),
        _circleAction(Icons.message_outlined),
        const SizedBox(width: 12),
        ElevatedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.calendar_month, size: 16),
          label: const Text('Book Appointment'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
  Widget _circleAction(IconData icon) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: const Color(0xFFFDF6F3),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 16, color: AdminColors.primary),
        onPressed: () {},
      ),
    );
  }
  Widget _inlineIconText(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFFCC8E81)),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF713933),
          ),
        ),
      ],
    );
  }
  // ── About + Vital signs ────────────────────────────────────
  Widget _buildInfoSection(PatientData patient) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final about = _buildAboutCard(patient);
        final vitals = _buildVitalsCard();
        if (constraints.maxWidth < 1000) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              about,
              const SizedBox(height: 24),
              vitals,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 5, child: about),
            const SizedBox(width: 24),
            Expanded(flex: 7, child: vitals),
          ],
        );
      },
    );
  }
  Widget _buildAboutCard(PatientData patient) {
    return _sectionCard(
      icon: Icons.person_outline,
      title: 'About',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tileWidth = (constraints.maxWidth - 12) / 2;
          return GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: tileWidth / 62,
            children: [
              _aboutTile(
                  icon: Icons.calendar_today,
                  label: 'DOB',
                  value: patient.dob.isNotEmpty ? patient.dob : 'N/A'),
              _aboutTile(
                  icon: Icons.bloodtype,
                  label: 'Blood Group',
                  value: patient.bloodType.isNotEmpty ? patient.bloodType : 'N/A'),
              _aboutTile(
                  icon: Icons.female,
                  label: 'Gender',
                  value: patient.gender.isNotEmpty ? patient.gender : 'N/A'),
              _aboutTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: patient.email),
            ],
          );
        },
      ),
    );
  }
  Widget _buildVitalsCard() {
    final vitalsAsync = ref.watch(vitalsForPatientProvider(widget.patientId));
    final vitals = vitalsAsync.valueOrNull ?? const <VitalLog>[];
    final latest = vitals.isEmpty ? null : vitals.first;

    final bp = latest == null
        ? '—'
        : '${latest.bpSystolic}/${latest.bpDiastolic}';
    final heartRate = latest?.heartRate?.toString() ?? '—';
    final spo2 = latest?.spo2?.toString() ?? '—';
    final temperature = latest == null ? '—' : latest.bodyTemp.toString();
    final respiratoryRate = latest?.respiratoryRate?.toString() ?? '—';
    final weight = latest?.weightKg?.toString() ?? '—';

    return _sectionCard(
      icon: Icons.monitor_heart_outlined,
      title: 'Vital Signs',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              latest == null
                  ? 'No vitals recorded yet.'
                  : 'Latest reading: ${DateFormat('dd MMM yyyy hh:mm a').format(latest.loggedAt)}',
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: AdminColors.textMuted,
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 640 ? 3 : 2;
              final tileWidth =
                  (constraints.maxWidth - 12 * (columns - 1)) / columns;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: tileWidth / 62,
                children: [
                  _vitalTile(
                      icon: Icons.water_drop_outlined,
                      label: 'Blood Pressure',
                      dot: const Color(0xFF10B981),
                      value: bp,
                      unit: 'mmHg'),
                  _vitalTile(
                      icon: Icons.monitor_heart_outlined,
                      label: 'Heart Rate',
                      dot: const Color(0xFFF43F5E),
                      value: heartRate,
                      unit: 'Bpm'),
                  _vitalTile(
                      icon: Icons.air,
                      label: 'SPO2',
                      dot: const Color(0xFF10B981),
                      value: spo2,
                      unit: '%'),
                  _vitalTile(
                      icon: Icons.device_thermostat,
                      label: 'Temperature',
                      dot: const Color(0xFF10B981),
                      value: temperature,
                      unit: '°F'),
                  _vitalTile(
                      icon: Icons.wind_power_outlined,
                      label: 'Respiratory rate',
                      dot: const Color(0xFFF43F5E),
                      value: respiratoryRate,
                      unit: 'rpm'),
                  _vitalTile(
                      icon: Icons.monitor_weight_outlined,
                      label: 'Weight',
                      dot: const Color(0xFF10B981),
                      value: weight,
                      unit: 'kg'),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
  Widget _sectionCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: AdminColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF5C312C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
  Widget _aboutTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return _tileBase(
      icon: icon,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label.toUpperCase(),
            style: GoogleFonts.nunito(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: const Color(0xFFCC8E81),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF5C312C),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
  Widget _vitalTile({
    required IconData icon,
    required String label,
    required Color dot,
    required String value,
    required String unit,
  }) {
    return _tileBase(
      icon: icon,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF713933),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  value,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF5C312C),
                  ),
                ),
              ),
              if (unit.isNotEmpty)
                Text(
                  '  $unit',
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFFCC8E81),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
  Widget _tileBase({required IconData icon, required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF6F3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF6E7E2)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: const Color(0xFFF0D6D0).withValues(alpha: 0.6)),
            ),
            child: Icon(icon, size: 16, color: const Color(0xFFA3544A)),
          ),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
  // ── Appointments / Transactions / Health Logs ──────────────
  Widget _buildAppointmentsCard() {
    final isHealthLogs = _selectedTab == 2;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTabBar(),
          const SizedBox(height: 16),
          if (isHealthLogs)
            _buildHealthLogsSection()
          else
            _buildDataTable(),
        ],
      ),
    );
  }
  Widget _buildDataTable() {
    final isTransaction = _selectedTab == 1;
    final columns = isTransaction ? _transactionColumns : _appointmentColumns;
    final id = widget.patientId;
    final List<Map<String, dynamic>> rows;
    final String emptyMsg;
    if (isTransaction) {
      final transactionsAsync =
          ref.watch(patientTransactionsProvider(widget.patientId));
      final transactions =
          transactionsAsync.valueOrNull ?? const <ClinicTransaction>[];
      rows = _applyDateRange(_transactionRowsFrom(transactions));
      emptyMsg = 'No transactions found';
    } else {
      final appointmentsAsync =
          ref.watch(patientAppointmentsProvider(widget.patientId));
      final appointments =
          appointmentsAsync.valueOrNull ?? const <Appointment>[];
      rows = _applyDateRange(_appointmentRowsFrom(appointments));
      emptyMsg = 'No appointments found';
    }
    return SizedBox(
      height: 470,
      child: MommoDataTable(
        key: ValueKey(
            '$_selectedTab-${_rangeStart?.toIso8601String()}-${_rangeEnd?.toIso8601String()}'),
        showSearch: true,
        searchHint: 'Search',
        columns: columns,
        rows: rows,
        pageSize: 8,
        emptyStateMessage: emptyMsg,
        toolbar: [
          _dateRangePill(),
          const SizedBox(width: 12),
          _filterButton(),
        ],
        rowActions: isTransaction
            ? (row) => const [
                  PopupMenuItem(
                      value: 'view', child: Text('View details')),
                ]
            : (row) => [
                  PopupMenuItem(value: 'view', child: Text('View details')),
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                ],
        onRowAction: (row, action) {
          final rowId = row['id'].toString();
          if (isTransaction) {
            if (action == 'view') _showTransactionDialog(row);
            return;
          }
          if (action == 'view') {
            context.go('/admin/patients/$id/appointment/$rowId');
          } else if (action == 'edit') {
            context.go('/admin/patients/$id/appointment/$rowId/edit');
          }
        },
      ),
    );
  }
  Widget _buildHealthLogsSection() {
    final vitalsAsync = ref.watch(vitalsForPatientProvider(widget.patientId));
    final symptomsAsync =
        ref.watch(symptomsForPatientProvider(widget.patientId));
    final vitals = vitalsAsync.valueOrNull ?? const <VitalLog>[];
    final symptoms = symptomsAsync.valueOrNull ?? const <SymptomEntry>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Health Logs (${vitals.length})',
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF5C312C),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _showLogVitalsDialog(),
              icon: const Icon(Icons.add, size: 15),
              label: const Text('Log Vitals'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (vitals.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFDF6F3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF6E7E2)),
            ),
            child: Text(
              'No vitals recorded yet. Use "Log Vitals" to record a reading for this patient.',
              style: GoogleFonts.nunito(
                  fontSize: 12, color: AdminColors.textMuted),
            ),
          )
        else
          ...vitals.take(10).map((log) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _healthLogRow(log),
              )),
        if (symptoms.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Reported Symptoms (${symptoms.length})',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF5C312C),
            ),
          ),
          const SizedBox(height: 8),
          ...symptoms.take(5).map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.medical_information_outlined,
                        size: 15, color: AdminColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.symptom,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF5C312C),
                        ),
                      ),
                    ),
                    Text(
                      '${s.severity.name} · ${DateFormat('dd MMM').format(s.loggedAt)}',
                      style: GoogleFonts.nunito(
                          fontSize: 11, color: AdminColors.textMuted),
                    ),
                  ],
                ),
              )),
        ],
      ],
    );
  }
  Widget _healthLogRow(VitalLog log) {
    final (bg, fg) = switch (log.riskLevel) {
      RiskLevel.low => (const Color(0xFFD1FAE5), const Color(0xFF047857)),
      RiskLevel.medium => (const Color(0xFFFEF3C7), const Color(0xFFB45309)),
      RiskLevel.high => (const Color(0xFFFFE4E6), const Color(0xFFBE123C)),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF6F3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF6E7E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'BP ${log.bpSystolic}/${log.bpDiastolic} mmHg · '
                  'BS ${log.bloodSugar} mg/dL · ${log.bodyTemp}°F'
                  '${log.weightKg == null ? '' : ' · ${log.weightKg} kg'}',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF5C312C),
                  ),
                ),
              ),
              Badge(
                label: RiskAssessmentService.riskLabel(log.riskLevel),
                backgroundColor: bg,
                foregroundColor: fg,
                radius: 14,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                '${DateFormat('dd MMM yyyy hh:mm a').format(log.loggedAt)} · '
                '${log.mood} · from ${log.loggedFrom}',
                style: GoogleFonts.nunito(
                    fontSize: 11, color: AdminColors.textMuted),
              ),
            ],
          ),
          if (log.prediction.labels.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: log.prediction.labels.entries.map((e) {
                final isOk = e.value == 'Normal';
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isOk
                        ? const Color(0xFFE8F5E9)
                        : const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${e.key}: ${e.value}',
                    style: GoogleFonts.nunito(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isOk
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFFE65100),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (log.prediction.probabilities.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _predictionProbabilitySummary(log.prediction),
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF5C312C),
              ),
            ),
          ],
          if (log.prediction.recommendedAction.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              log.prediction.recommendedAction,
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: const Color(0xFF713933),
              ),
            ),
          ],
          if (log.prediction.source == 'rules') ...[
            const SizedBox(height: 4),
            Text(
              'Rules-based estimate (model unavailable)',
              style: GoogleFonts.nunito(
                fontSize: 10,
                color: AdminColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _predictionProbabilitySummary(VitalPrediction prediction) {
    String pct(String key) =>
        '${((prediction.probabilities[key] ?? 0) * 100).round()}%';
    return 'Low ${pct('low')} · Moderate ${pct('medium')} · High ${pct('high')}';
  }

  void _showLogVitalsDialog() {
    final sysCtrl = TextEditingController(text: '120');
    final diaCtrl = TextEditingController(text: '80');
    final bsCtrl = TextEditingController(text: '95');
    final tempCtrl = TextEditingController();
    final ageCtrl = TextEditingController(text: _patient.age);
    final hrCtrl = TextEditingController();
    var mood = 'Okay';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.monitor_heart_outlined,
                size: 20, color: AdminColors.primary),
            const SizedBox(width: 8),
            Text(
              'Log Vitals — ${_patient.name}',
              style: GoogleFonts.nunito(
                  fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: SizedBox(
          width: 460,
          child: StatefulBuilder(
            builder: (dialogContext, setDialogState) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _vitalField('Systolic mmHg', sysCtrl),
                  const SizedBox(height: 10),
                  _vitalField('Diastolic mmHg', diaCtrl),
                  const SizedBox(height: 10),
                  _vitalField('Blood Sugar mg/dL', bsCtrl),
                  const SizedBox(height: 10),
                  _vitalField('Body Temp °F', tempCtrl),
                  const SizedBox(height: 10),
                  _vitalField('Heart Rate bpm', hrCtrl),
                  const SizedBox(height: 10),
                  _vitalField('Age years', ageCtrl),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: mood,
                    decoration: const InputDecoration(
                      labelText: 'Mood',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: ['Happy', 'Calm', 'Okay', 'Anxious', 'Sad']
                        .map((m) => DropdownMenuItem(
                            value: m, child: Text(m, style: TextStyle(fontSize: 13))))
                        .toList(),
                    onChanged: (v) => setDialogState(() => mood = v ?? mood),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final sys = int.tryParse(sysCtrl.text.trim());
              final dia = int.tryParse(diaCtrl.text.trim());
              final bs = int.tryParse(bsCtrl.text.trim());
              final temp = double.tryParse(tempCtrl.text.trim());
              final age = int.tryParse(ageCtrl.text.trim());
              final heartRate = int.tryParse(hrCtrl.text.trim());
              if (sys == null ||
                  dia == null ||
                  bs == null ||
                  temp == null ||
                  age == null ||
                  heartRate == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Please complete all readings, including age and heart rate.')),
                );
                return;
              }
              if (age < 10 ||
                  age > 60 ||
                  heartRate < 30 ||
                  heartRate > 220 ||
                  sys < 60 ||
                  sys > 250 ||
                  dia < 30 ||
                  dia > 150 ||
                  bs < 0 ||
                  bs > 600 ||
                  temp < 80 ||
                  temp > 125) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'One or more readings are outside the accepted range.')),
                );
                return;
              }
              final base = VitalLog(
                id: 'staff-${DateTime.now().millisecondsSinceEpoch}',
                age: age,
                bpSystolic: sys,
                bpDiastolic: dia,
                bloodSugar: bs,
                bodyTemp: temp,
                heartRate: heartRate,
                mood: mood,
                loggedAt: DateTime.now(),
                loggedFrom: 'staff',
              );
              final prediction =
                  await ref.read(predictionServiceProvider).assess(base);
              final log = base.copyWith(prediction: prediction);
              try {
                await ref
                    .read(vitalsRepositoryProvider)
                    .saveVital(widget.patientId, log);
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                final sourceNote =
                    prediction.source == 'api' ? '' : ' (rules-based estimate)';
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Saved — Predicted risk: ${RiskAssessmentService.riskLabel(log.riskLevel)}$sourceNote'),
                  ),
                );
              } catch (e) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(e is StateError
                        ? e.message
                        : 'Could not save the reading. Please try again.'),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
  Widget _vitalField(String label, TextEditingController controller) {
    return Row(
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted),
          ),
        ),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: GoogleFonts.nunito(fontSize: 13),
            decoration: InputDecoration(
              isDense: true,
              border: const OutlineInputBorder(),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
        ),
      ],
    );
  }
  void _showTransactionDialog(Map<String, dynamic> row) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.receipt_long_outlined,
                size: 20, color: AdminColors.primary),
            const SizedBox(width: 8),
            Text(
              'Transaction Details',
              style: GoogleFonts.nunito(
                  fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _dialogDetail('Date & Time', row['datetime'].toString()),
            _dialogDetail('Description', row['description'].toString()),
            _dialogDetail('Amount', row['amount'].toString()),
            _dialogDetail('Method', row['method'].toString()),
            _dialogDetail('Status', row['status'].toString()),
            if ((row['reference'] ?? '').toString().isNotEmpty)
              _dialogDetail('Reference', row['reference'].toString()),
            if (row['amountPaid'] != null)
              _dialogDetail('Amount Paid',
                  Formatters.currency(row['amountPaid'] as num)),
            if (row['changeAmount'] != null)
              _dialogDetail('Change',
                  Formatters.currency(row['changeAmount'] as num)),
            if ((row['items'] as List?)?.isNotEmpty ?? false) ...[
              const Divider(height: 18),
              ...(row['items'] as List)
                  .cast<TransactionItemSnapshot>()
                  .map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.name} (x${item.quantity})',
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  color: AdminColors.textSecondary,
                                ),
                              ),
                            ),
                            Text(
                              Formatters.currency(item.total),
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AdminColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      )),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('TOTAL',
                      style: GoogleFonts.fredoka(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.primary)),
                  Text(
                    row['amount'].toString(),
                    style: GoogleFonts.fredoka(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.primary),
                  ),
                ],
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  Widget _dialogDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: GoogleFonts.nunito(
                  fontSize: 12, color: AdminColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildTabBar() {
    return Row(
      children: [
        _buildTab(0, 'Appointments'),
        const SizedBox(width: 24),
        _buildTab(1, 'Transactions'),
        const SizedBox(width: 24),
        _buildTab(2, 'Health Logs'),
      ],
    );
  }
  Widget _buildTab(int index, String label) {
    final selected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? AdminColors.primary : const Color(0xFFB0A0A0),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 2,
            width: 60,
            decoration: BoxDecoration(
              color: selected ? AdminColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
  Widget _dateRangePill() {
    final hasRange = _rangeStart != null && _rangeEnd != null;
    final label = hasRange
        ? '${_dateFormat.format(_rangeStart!)} - ${_dateFormat.format(_rangeEnd!)}'
        : 'All dates';
    return InkWell(
      onTap: hasRange ? _clearDateRange : _pickDateRange,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: hasRange ? const Color(0xFFFFF1EC) : AdminColors.cardBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: hasRange ? AdminColors.primary : AdminColors.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today,
                size: 13, color: Color(0xFFCC8E81)),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF713933),
              ),
            ),
            if (hasRange) ...[
              const SizedBox(width: 6),
              const Icon(Icons.close, size: 13, color: AdminColors.primary),
            ],
          ],
        ),
      ),
    );
  }
  Widget _filterButton() {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      onSelected: (value) {
        if (value == 'range') _pickDateRange();
        if (value == 'clear') _clearDateRange();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AdminColors.cardBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AdminColors.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune, size: 13, color: AdminColors.primary),
            const SizedBox(width: 6),
            Text(
              'Filter',
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AdminColors.primary,
              ),
            ),
          ],
        ),
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'range',
          child: Row(children: [
            Icon(Icons.date_range, size: 16),
            SizedBox(width: 8),
            Text('Filter by date range'),
          ]),
        ),
        const PopupMenuItem(
          value: 'clear',
          child: Row(children: [
            Icon(Icons.clear_all, size: 16),
            SizedBox(width: 8),
            Text('Clear filter'),
          ]),
        ),
      ],
    );
  }
  Widget _statusBadge(String status) {
    (Color, Color) colors() {
      return switch (status) {
        'Inpatient' => (const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
        'Outpatient' => (const Color(0xFFFEF3C7), const Color(0xFFB45309)),
        'Cancelled' || 'Refunded' =>
          (const Color(0xFFFFE4E6), const Color(0xFFBE123C)),
        'Schedule' || 'Pending' =>
          (const Color(0xFFDBEAFE), const Color(0xFF1D4ED8)),
        'Confirmed' || 'Paid' =>
          (const Color(0xFFD1FAE5), const Color(0xFF047857)),
        _ => (const Color(0xFFF3F4F6), const Color(0xFF6B7280)),
      };
    }
    final (bg, fg) = colors();
    return Badge(
      label: status,
      backgroundColor: bg,
      foregroundColor: fg,
      radius: 20,
    );
  }
  Color get _borderColor => const Color(0xFFF0D6D0).withValues(alpha: 0.6);
  List<MommoTableColumn> get _appointmentColumns => [
        const MommoTableColumn(
            label: 'Date & Time', sortKey: 'datetime', flex: 2),
        const MommoTableColumn(label: 'Mode', sortKey: 'mode', flex: 1),
        MommoTableColumn(
          label: 'Status',
          sortKey: 'status',
          flex: 2,
          cellBuilder: (row, value) => _statusBadge(value.toString()),
        ),
        const MommoTableColumn(label: '', sortKey: 'action', width: 60),
      ];
  List<MommoTableColumn> get _transactionColumns => [
        const MommoTableColumn(
            label: 'Date & Time', sortKey: 'datetime', flex: 2),
        const MommoTableColumn(
            label: 'Description', sortKey: 'description', flex: 3),
        const MommoTableColumn(label: 'Amount', sortKey: 'amount', flex: 1),
        const MommoTableColumn(label: 'Method', sortKey: 'method', flex: 1),
        MommoTableColumn(
          label: 'Status',
          sortKey: 'status',
          flex: 2,
          cellBuilder: (row, value) => _statusBadge(value.toString()),
        ),
        const MommoTableColumn(label: '', sortKey: 'action', width: 60),
      ];
}


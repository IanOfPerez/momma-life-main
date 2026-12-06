import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/web/screens/patients/patients_screen.dart';

class AppointmentEditScreen extends ConsumerStatefulWidget {
  final String patientId;
  final String appointmentId;

  const AppointmentEditScreen({
    super.key,
    required this.patientId,
    required this.appointmentId,
  });

  @override
  ConsumerState<AppointmentEditScreen> createState() =>
      _AppointmentEditScreenState();
}

class _AppointmentEditScreenState extends ConsumerState<AppointmentEditScreen> {
  late DateTime _startAt;
  String? _mode;
  String? _status;
  bool _statusLoaded = false;

  @override
  void initState() {
    super.initState();
    final all = ref.read(appointmentsProvider).valueOrNull ?? <Appointment>[];
    Appointment appointment = Appointment(
      id: widget.appointmentId,
      patientId: widget.patientId,
      startAt: DateTime.now(),
      service: '',
    );
    for (final a in all) {
      if (a.id == widget.appointmentId) {
        appointment = a;
        break;
      }
    }
    _startAt = appointment.startAt;
    _mode = appointment.mode;
    _status = appointment.status;
    _statusLoaded = true;
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apptsAsync = ref.watch(patientAppointmentsProvider(widget.patientId));
    final appointment = apptsAsync.valueOrNull
        ?.where((a) => a.id == widget.appointmentId)
        .firstOrNull;
    if (!_statusLoaded || appointment == null) {
      return _buildNotFound();
    }
    final real = ref
        .watch(patientsProvider)
        .valueOrNull
        ?.where((p) => p.id == widget.patientId)
        .firstOrNull;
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
          Text(
            'Edit Appointment',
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
              border: Border.all(
                  color: const Color(0xFFF0D6D0).withValues(alpha: 0.6)),
            ),
            child: Form(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('Date & Time'),
                  const SizedBox(height: 6),
                  _buildDateField(appointment.startAt),
                  const SizedBox(height: 16),
                  _fieldLabel('Mode'),
                  const SizedBox(height: 6),
                  _buildDropdown(
                    value: _mode,
                    items: const ['In-Person', 'Online'],
                    onChanged: (v) => setState(() => _mode = v),
                  ),
                  const SizedBox(height: 16),
                  _fieldLabel('Status'),
                  const SizedBox(height: 6),
                  _buildDropdown(
                    value: _status,
                    items: const [
                      'Schedule',
                      'Confirmed',
                      'Inpatient',
                      'Outpatient',
                      'Cancelled',
                    ],
                    onChanged: (v) => setState(() => _status = v),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.check, size: 16),
                        label: Text('Save Changes',
                            style: GoogleFonts.nunito(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      TextButton(
                        onPressed: () =>
                            context.go('/admin/patients/${widget.patientId}'),
                        child: Text('Cancel',
                            style: GoogleFonts.nunito(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _save() {
    final valid = _mode != null && _status != null;
    if (!valid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields')),
      );
      return;
    }
    final appts = ref.read(patientAppointmentsProvider(widget.patientId));
    final appointment = appts.valueOrNull
        ?.where((a) => a.id == widget.appointmentId)
        .firstOrNull;
    if (appointment != null) {
      final updated = appointment.copyWith(
        startAt: _startAt,
        mode: _mode,
        status: _status,
      );
      ref.read(appointmentsRepositoryProvider).updateAppointment(updated);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Appointment ${widget.appointmentId} updated')),
    );
    context.go('/admin/patients/${widget.patientId}');
  }

  Widget _buildDateField(DateTime value) {
    return InkWell(
      onTap: _pickDateTime,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF6F3),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFF0D6D0)),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today,
                size: 16, color: AdminColors.primary),
            const SizedBox(width: 10),
            Text(
              _formatDateTime(value),
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AdminColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final date = '${dt.day.toString().padLeft(2, '0')} '
        '${_monthAbbr(dt.month)} ${dt.year}';
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$date - $h:$minute $period';
  }

  String _monthAbbr(int m) =>
      const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep',
        'Oct', 'Nov', 'Dec'][m - 1];

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startAt),
    );
    if (time == null || !mounted) return;
    setState(() {
      _startAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Widget _buildBackNav(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/admin/patients/${widget.patientId}'),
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

  Widget _buildNotFound() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.event_busy, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text('Appointment not found',
              style: GoogleFonts.nunito(fontSize: 16, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.nunito(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AdminColors.textSecondary,
      ),
    );
  }

  Widget _buildDropdown({
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF6F3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF0D6D0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text('Select',
              style:
                  GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted)),
          items: items
              .map((e) => DropdownMenuItem(
                  value: e,
                  child: Text(e,
                      style: GoogleFonts.nunito(fontSize: 13))))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
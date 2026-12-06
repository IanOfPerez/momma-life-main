import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/domain/entities/clinic_service.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/web/widgets/mommo_data_table.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';

class AdminAppointmentsScreen extends ConsumerStatefulWidget {
  const AdminAppointmentsScreen({super.key});

  @override
  ConsumerState<AdminAppointmentsScreen> createState() =>
      _AdminAppointmentsScreenState();
}

class _AdminAppointmentsScreenState
    extends ConsumerState<AdminAppointmentsScreen> {
  String _statusFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final apptsAsync = ref.watch(appointmentsProvider);
    final patients =
        ref.watch(patientsProvider).valueOrNull ?? const <Patient>[];
    if (apptsAsync.hasError) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Could not load appointments.\n${apptsAsync.error}',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(color: AdminColors.textSecondary),
          ),
        ),
      );
    }
    final appointments = apptsAsync.valueOrNull ?? const <Appointment>[];
    final rows = _buildRows(appointments, patients);

    final filteredRows = _statusFilter == 'All'
        ? rows
        : rows
            .where((r) => r['status'] == _statusFilter)
            .toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: MommoDataTable(
        showSearch: true,
        searchHint: 'Search appointments...',
        header: Text('Appointments',
            style: GoogleFonts.fredoka(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AdminColors.textPrimary)),
        toolbar: [
          _buildStatusFilter(),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.download, size: 18),
            label: Text('Export', style: GoogleFonts.nunito(fontSize: 13)),
            style: TextButton.styleFrom(
                foregroundColor: AdminColors.textSecondary),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: _showNewAppointmentDialog,
            icon: const Icon(Icons.add, size: 18),
            label: Text('New Appointment',
                style: GoogleFonts.nunito(fontSize: 13)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
        columns: [
          const MommoTableColumn(
              label: 'Patient', sortKey: 'patient', flex: 2),
          const MommoTableColumn(
              label: 'Service', sortKey: 'service', flex: 2),
          const MommoTableColumn(
              label: 'Date', sortKey: 'date', flex: 1, sortable: true),
          const MommoTableColumn(
              label: 'Time', sortKey: 'time', flex: 1),
          const MommoTableColumn(
              label: 'Type', sortKey: 'type', flex: 1),
          MommoTableColumn(
            label: 'Status',
            sortKey: 'status',
            flex: 1,
            sortable: true,
            cellBuilder: (row, value) =>
                _buildStatusBadge(value.toString()),
          ),
          const MommoTableColumn(
              label: 'Actions', sortKey: 'actions', width: 60),
        ],
        rows: filteredRows,
        rowActions: (row) => [
          PopupMenuItem(
              value: 'view',
              child: Row(children: [
                const Icon(Icons.visibility, size: 16),
                const SizedBox(width: 8),
                Text('View')
              ])),
          PopupMenuItem(
              value: 'edit',
              child: Row(children: [
                const Icon(Icons.edit, size: 16),
                const SizedBox(width: 8),
                Text('Edit')
              ])),
          PopupMenuItem(
              value: 'cancel',
              child: Row(children: [
                const Icon(Icons.cancel_outlined, size: 16),
                const SizedBox(width: 8),
                Text('Cancel')
              ])),
        ],
        onRowAction: (row, action) {
          final patientId = row['patientId'].toString();
          final id = row['id'].toString();
          switch (action) {
            case 'view':
              context.go('/admin/patients/$patientId/appointment/$id');
              break;
            case 'edit':
              context.go('/admin/patients/$patientId/appointment/$id/edit');
              break;
            case 'cancel':
              _cancelAppointment(patientId, id);
              break;
          }
        },
        emptyStateMessage: 'No appointments found',
      ),
    );
  }

  List<Map<String, dynamic>> _buildRows(
    List<Appointment> appointments,
    List<Patient> patients,
  ) {
    return appointments.map((a) {
      Patient? patient;
      for (final p in patients) {
        if (p.id == a.patientId) {
          patient = p;
          break;
        }
      }
      return {
        'id': a.id,
        'patientId': a.patientId,
        'patient': patient?.name ?? 'Patient ${a.patientId}',
        'service': a.service,
        'date': DateFormat('MMM d, yyyy').format(a.startAt),
        'time': DateFormat('hh:mm a').format(a.startAt),
        'type': a.mode,
        'status': a.status,
      };
    }).toList();
  }

  Widget _buildStatusFilter() {
    return Container(
      height: 38,
      width: 150,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _statusFilter,
          isDense: true,
          isExpanded: true,
          style: GoogleFonts.nunito(
              fontSize: 13, color: AdminColors.textSecondary),
          items: ['All', 'Schedule', 'Confirmed', 'Completed', 'Cancelled']
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _statusFilter = v);
          },
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    return switch (status) {
      'Confirmed' || 'Inpatient' => Badge(
          label: status,
          backgroundColor: AdminColors.successBg,
          foregroundColor: AdminColors.success,
        ),
      'Completed' => Badge(
          label: status,
          backgroundColor: AdminColors.warningBg,
          foregroundColor: AdminColors.warning,
        ),
      'Cancelled' => Badge(
          label: status,
          backgroundColor: AdminColors.errorBg,
          foregroundColor: AdminColors.error,
        ),
      _ => Badge(
          label: status,
          backgroundColor: AdminColors.pageBg,
          foregroundColor: AdminColors.textMuted,
        ),
    };
  }

  void _showNewAppointmentDialog() {
    showDialog(
      context: context,
      builder: (context) =>
          _NewAppointmentDialog(onSave: _createAppointment),
    );
  }

  Future<void> _createAppointment(Appointment appointment) async {
    await ref
        .read(appointmentsRepositoryProvider)
        .createAppointment(appointment);
    if (!mounted) return;
    final count = appointment.services.length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'Appointment created for $count service${count > 1 ? 's' : ''}')),
    );
  }

  Future<void> _cancelAppointment(String patientId, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel appointment?'),
        content: const Text(
            'Cancel this appointment? The reason field will be marked as cancelled by staff.'),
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
          appointmentId: id,
          patientId: patientId,
          reason: 'Cancelled by staff',
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Appointment cancelled')),
    );
  }
}

class _NewAppointmentDialog extends ConsumerStatefulWidget {
  final ValueChanged<Appointment> onSave;

  const _NewAppointmentDialog({required this.onSave});

  @override
  ConsumerState<_NewAppointmentDialog> createState() =>
      _NewAppointmentDialogState();
}

class _NewAppointmentDialogState
    extends ConsumerState<_NewAppointmentDialog> {
  String? _patientId;
  final Set<String> _selectedServices = {};
  DateTime? _date;
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  String _mode = 'In-Person';

  @override
  Widget build(BuildContext context) {
    final services =
        ref.watch(servicesProvider).valueOrNull ?? const <ClinicService>[];
    final patients =
        ref.watch(patientsProvider).valueOrNull ?? const <Patient>[];

    return AlertDialog(
      title: const Text('New Appointment'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _dropdown('Patient', _patientId, _patientOptions(patients),
                (v) => setState(() => _patientId = v)),
            const SizedBox(height: 16),
            Text('Services',
                style: GoogleFonts.nunito(
                    fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Select one or more',
                style: GoogleFonts.nunito(
                    fontSize: 11, color: Colors.grey[500])),
            const SizedBox(height: 8),
            if (services.isEmpty)
              Text('No services available',
                  style: GoogleFonts.nunito(
                      fontSize: 12, color: Colors.grey[500]))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: services.map((s) {
                  final selected = _selectedServices.contains(s.name);
                  return FilterChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(s.name),
                        if (s.price > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            '₱${s.price.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white70
                                  : Colors.grey[500],
                            ),
                          ),
                        ],
                      ],
                    ),
                    selected: selected,
                    onSelected: (v) => setState(() {
                      if (v) {
                        _selectedServices.add(s.name);
                      } else {
                        _selectedServices.remove(s.name);
                      }
                    }),
                    selectedColor: AdminColors.primary,
                    checkmarkColor: Colors.white,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected
                          ? AdminColors.primary
                          : AdminColors.cardBorder,
                    ),
                    labelStyle: GoogleFonts.nunito(
                      fontSize: 12,
                      color: selected ? Colors.white : AdminColors.textPrimary,
                    ),
                  );
                }).toList(),
              ),
            if (_selectedServices.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AdminColors.pageBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected (${_selectedServices.length})',
                        style: GoogleFonts.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AdminColors.textMuted)),
                    const SizedBox(height: 4),
                    ..._selectedServices.map((name) => Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text('• $name',
                              style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  color: AdminColors.textSecondary)),
                        )),
                    const SizedBox(height: 4),
                    Text(
                      'Total: ₱${_totalPrice(services).toStringAsFixed(0)}',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            _dropdown('Mode', _mode, const ['In-Person', 'Online'],
                (v) => setState(() => _mode = v ?? 'In-Person')),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text(_date == null
                  ? 'Select Date'
                  : DateFormat('MMM d, yyyy').format(_date!)),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickTime,
              icon: const Icon(Icons.access_time, size: 16),
              label: Text(_time.format(context)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Create'),
        ),
      ],
    );
  }

  num _totalPrice(List<ClinicService> services) {
    num total = 0;
    for (final s in services) {
      if (_selectedServices.contains(s.name)) {
        total += s.price;
      }
    }
    return total;
  }

  List<String> _patientOptions(List<Patient> patients) =>
      patients.map((p) => p.id).toList();

  Widget _dropdown(String label, String? value, List<String> items,
      ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: items
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _save() {
    if (_patientId == null || _selectedServices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select patient and at least one service')),
      );
      return;
    }
    final startAt = DateTime(
      _date?.year ?? DateTime.now().year,
      _date?.month ?? DateTime.now().month,
      _date?.day ?? DateTime.now().day,
      _time.hour,
      _time.minute,
    );
    final allSelected = _selectedServices.toList();
    final serviceString = allSelected.join(', ');
    widget.onSave(Appointment(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      patientId: _patientId!,
      startAt: startAt,
      service: serviceString,
      services: allSelected,
      mode: _mode,
      status: 'Schedule',
    ));
    Navigator.pop(context);
  }
}
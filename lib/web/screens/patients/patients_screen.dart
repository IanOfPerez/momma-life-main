import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/services/patient_account_service.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/core/utils/age_utils.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/web/widgets/add_patient_dialog.dart';
import 'package:mommolife/web/widgets/mommo_data_table.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';

class PatientsScreen extends ConsumerStatefulWidget {
  const PatientsScreen({super.key});

  @override
  ConsumerState<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends ConsumerState<PatientsScreen> {
  bool _isTableView = false;
  String _statusFilter = 'All';

  List<Map<String, dynamic>> get _filteredPatients {
    final firestorePatients =
        ref.watch(patientsProvider).valueOrNull ?? const <Patient>[];
    final list = firestorePatients.isNotEmpty
        ? firestorePatients
            .map((p) => {
                  'id': p.id,
                  'name': p.name,
                  'email': p.email,
                  'phone': p.phone,
                  'edd': p.edd != null
                      ? DateFormat('MMM d, yyyy').format(p.edd!)
                      : '—',
                  'age': ageFromDob(p.dob)?.toString() ?? '—',
                  'lastVisit': p.lastVisited != null
                      ? DateFormat('MMM d, yyyy').format(p.lastVisited!)
                      : '—',
                  'location': p.address.isNotEmpty ? p.address : '—',
                  'status': 'Active',
                })
            .toList()
        : _patientsData;

    return list.where((p) {
      final matchesStatus =
          _statusFilter == 'All' || p['status'] == _statusFilter;
      return matchesStatus;
    }).toList();
  }

  void _viewPatient(Map<String, dynamic> patient) {
    context.go('/admin/patients/${patient['id']}');
  }

  Future<void> _showAddPatientDialog() async {
    final data = await showAddPatientDialog(context);
    if (data == null || !mounted) return;
    await _createPatient(data);
  }

  Future<void> _createPatient(NewPatientData data) async {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final datasource = ref.read(usersDataSourceProvider);
    var patient = data.patient;
    var pregnancy = data.pregnancy;
    var accountCreated = false;

    try {
      if (patient.email.trim().isNotEmpty) {
        // Clinic-first account: create the Auth user, then write the patient
        // and pregnancy documents with the new UID. The callback rolls the
        // Auth user back if the Firestore write fails.
        await ref.read(patientAccountServiceProvider).createPatientAccount(
              email: patient.email,
              password: data.password,
              displayName: patient.name,
              saveProfile: (uid) async {
                patient = data.patient.copyWith(id: uid);
                final savedPregnancy =
                    data.pregnancy?.copyWith(patientId: uid);
                pregnancy = savedPregnancy;
                await datasource.savePatient(patient);
                if (savedPregnancy != null) {
                  await datasource.savePregnancy(uid, savedPregnancy);
                }
              },
            );
        accountCreated = true;
      } else {
        await datasource.savePatient(patient);
        if (pregnancy != null) {
          await datasource.savePregnancy(patient.id, pregnancy);
        }
      }
      if (!mounted) return;
      if (accountCreated) {
        await _showCredentialsDialog(patient, data.password);
      } else {
        messenger.showSnackBar(SnackBar(
          content: Text('Patient ${patient.name} added successfully.'),
        ));
      }
    } on PatientAccountException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not save the patient. Please try again.')));
    }
  }

  Future<void> _showCredentialsDialog(
      Patient patient, String password) async {
    final email = patient.email;
    final name = patient.name;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Patient account created',
          style: GoogleFonts.fredoka(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AdminColors.textPrimary,
          ),
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$name can now sign in to the MommaLife app with these credentials.',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: AdminColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              _credentialLine('Email', email),
              _credentialLine('Temporary password', password),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFF3D7B5)),
                ),
                child: Text(
                  'The app will require the patient to change this password on first login.',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: const Color(0xFF8A5A20),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(
                  ClipboardData(text: '$email\n$password'));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Credentials copied.')),
              );
            },
            child: const Text('Copy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _credentialLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11,
              color: AdminColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          SelectableText(
            value,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AdminColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Patients',
                  style: GoogleFonts.fredoka(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: AdminColors.textPrimary)),
              ElevatedButton.icon(
                onPressed: _showAddPatientDialog,
                icon: const Icon(Icons.person_add, size: 16),
                label: const Text('New Patient'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  textStyle: GoogleFonts.nunito(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildStatusFilter(),
          const SizedBox(height: 16),
          Expanded(
            child: _isTableView ? _buildTableView() : _buildCardView(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilter() {
    return Row(
      children: [
        Container(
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
              items: ['All', 'Active', 'Scheduled', 'Completed', 'Cancelled']
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _statusFilter = v);
              },
            ),
          ),
        ),
        const SizedBox(width: 12),
        _buildViewToggle(),
      ],
    );
  }

  Widget _buildViewToggle() {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToggleBtn(
              Icons.table_rows, _isTableView, () => setState(() => _isTableView = true)),
          Container(width: 1, color: AdminColors.divider),
          _buildToggleBtn(
              Icons.grid_view, !_isTableView, () => setState(() => _isTableView = false)),
        ],
      ),
    );
  }

  Widget _buildToggleBtn(IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 38,
        height: 38,
        child: Icon(icon,
            size: 18,
            color: isActive ? AdminColors.primary : AdminColors.textMuted),
      ),
    );
  }

  // ── Table View ───────────────────────────────────────────────
  Widget _buildTableView() {
    return MommoDataTable(
      showSearch: true,
      searchHint: 'Search patients...',
      columns: [
        const MommoTableColumn(
            label: 'Patient', sortKey: 'name', flex: 3, sortable: true),
        const MommoTableColumn(
            label: 'Email', sortKey: 'email', flex: 3, sortable: true),
        const MommoTableColumn(
            label: 'Phone', sortKey: 'phone', flex: 2),
        const MommoTableColumn(
            label: 'EDD', sortKey: 'edd', flex: 2, sortable: true),
        MommoTableColumn(
          label: 'Status',
          sortKey: 'status',
          flex: 2,
          sortable: true,
          cellBuilder: (row, value) => _buildStatusBadge(value.toString()),
        ),
        const MommoTableColumn(
            label: 'Action', sortKey: 'action', width: 60),
      ],
      rows: _filteredPatients,
      onRowTap: (row) => _viewPatient(row),
      rowActions: (row) => [
        const PopupMenuItem(
            value: 'view',
            child: Row(children: [
              Icon(Icons.visibility, size: 16),
              SizedBox(width: 8),
              Text('View')
            ])),
        const PopupMenuItem(
            value: 'edit',
            child: Row(children: [
              Icon(Icons.edit, size: 16),
              SizedBox(width: 8),
              Text('Edit')
            ])),
        const PopupMenuItem(
            value: 'archive',
            child: Row(children: [
              Icon(Icons.archive, size: 16),
              SizedBox(width: 8),
              Text('Archive')
            ])),
      ],
      onRowAction: (row, action) {
        if (action == 'view') _viewPatient(row);
      },
      emptyStateMessage: 'No patients found',
    );
  }

  Widget _buildStatusBadge(String status) {
    return switch (status) {
      'Active' => Badge(
          label: status,
          backgroundColor: AdminColors.successBg,
          foregroundColor: AdminColors.success,
        ),
      'Scheduled' => Badge(
          label: status,
          backgroundColor: const Color(0xFFEBF0FF),
          foregroundColor: AdminColors.chartBlue,
        ),
      'Completed' => Badge(
          label: status,
          backgroundColor: const Color(0xFFF0FFF4),
          foregroundColor: const Color(0xFF38A169),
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

  // ── Card View ────────────────────────────────────────────────
  Widget _buildCardView() {
    final patients = _filteredPatients;
    if (patients.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 48, color: AdminColors.textLight),
            const SizedBox(height: 12),
            Text('No patients found',
                style: GoogleFonts.nunito(
                    fontSize: 14, color: AdminColors.textMuted)),
          ],
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1000
            ? 4
            : constraints.maxWidth > 700
                ? 3
                : constraints.maxWidth > 450
                    ? 2
                    : 1;
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.25,
          children: patients.map((p) => _buildPatientCard(p)).toList(),
        );
      },
    );
  }

  Widget _buildPatientCard(Map<String, dynamic> patient) {
    final name = patient['name'].toString();
    final initials = name
        .split(' ')
        .map((n) => n[0])
        .take(2)
        .join();

    return GestureDetector(
      onTap: () => _viewPatient(patient),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AdminColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AdminColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AdminColors.accentPink,
                  child: Text(initials,
                      style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.primary)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AdminColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(patient['email'].toString(),
                          style: GoogleFonts.nunito(
                              fontSize: 12, color: AdminColors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: Icon(Icons.more_vert,
                      size: 18, color: AdminColors.textMuted),
                  onSelected: (value) {
                    if (value == 'view') _viewPatient(patient);
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                        value: 'view',
                        child: Row(children: [
                          Icon(Icons.visibility, size: 16),
                          SizedBox(width: 8),
                          Text('View')
                        ])),
                    const PopupMenuItem(
                        value: 'edit',
                        child: Row(children: [
                          Icon(Icons.edit, size: 16),
                          SizedBox(width: 8),
                          Text('Edit')
                        ])),
                    const PopupMenuItem(
                        value: 'archive',
                        child: Row(children: [
                          Icon(Icons.archive, size: 16),
                          SizedBox(width: 8),
                          Text('Archive')
                        ])),
                  ],
                ),
              ],
            ),
            const Spacer(),
            _buildStatusBadge(patient['status'].toString()),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.phone, size: 13, color: AdminColors.textLight),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(patient['phone'].toString(),
                        style: GoogleFonts.nunito(
                            fontSize: 11, color: AdminColors.textMuted),
                        overflow: TextOverflow.ellipsis)),
                Icon(Icons.calendar_today,
                    size: 13, color: AdminColors.textLight),
                const SizedBox(width: 6),
                Text('EDD: ${patient['edd']}',
                    style: GoogleFonts.nunito(
                        fontSize: 11, color: AdminColors.textMuted)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 13, color: AdminColors.textLight),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(
                        patient['location']?.toString() ?? '—',
                        style: GoogleFonts.nunito(
                            fontSize: 11, color: AdminColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.history, size: 13, color: AdminColors.textLight),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(
                        'Last visit: ${patient['lastVisit'] ?? '—'}',
                        style: GoogleFonts.nunito(
                            fontSize: 11, color: AdminColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 6),
                Text('Age ${patient['age'] ?? '—'}',
                    style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Data ────────────────────────────────────────────────────
const _patientsData = [
  {
    'id': '1',
    'name': 'Maria Santos',
    'email': 'maria.santos@email.com',
    'phone': '0917-123-4567',
    'edd': 'Mar 15, 2025',
    'status': 'Active',
  },
  {
    'id': '2',
    'name': 'Juan Dela Cruz',
    'email': 'juan.dc@email.com',
    'phone': '0918-234-5678',
    'edd': 'Apr 2, 2025',
    'status': 'Scheduled',
  },
  {
    'id': '3',
    'name': 'Ana Reyes',
    'email': 'ana.reyes@email.com',
    'phone': '0919-345-6789',
    'edd': 'Feb 28, 2025',
    'status': 'Completed',
  },
  {
    'id': '4',
    'name': 'Jose Garcia',
    'email': 'jose.g@email.com',
    'phone': '0920-456-7890',
    'edd': 'May 10, 2025',
    'status': 'Active',
  },
  {
    'id': '5',
    'name': 'Rosa Mendoza',
    'email': 'rosa.m@email.com',
    'phone': '0921-567-8901',
    'edd': 'Jan 20, 2025',
    'status': 'Cancelled',
  },
  {
    'id': '6',
    'name': 'Pedro Cruz',
    'email': 'pedro.c@email.com',
    'phone': '0922-678-9012',
    'edd': 'Jun 5, 2025',
    'status': 'Scheduled',
  },
  {
    'id': '7',
    'name': 'Elena Torres',
    'email': 'elena.t@email.com',
    'phone': '0923-789-0123',
    'edd': 'Mar 22, 2025',
    'status': 'Active',
  },
  {
    'id': '8',
    'name': 'Miguel Santos',
    'email': 'miguel.s@email.com',
    'phone': '0924-890-1234',
    'edd': 'Apr 18, 2025',
    'status': 'Scheduled',
  },
  {
    'id': '9',
    'name': 'Sofia Reyes',
    'email': 'sofia.r@email.com',
    'phone': '0925-901-2345',
    'edd': 'May 30, 2025',
    'status': 'Active',
  },
  {
    'id': '10',
    'name': 'David Lim',
    'email': 'david.l@email.com',
    'phone': '0926-012-3456',
    'edd': 'Feb 14, 2025',
    'status': 'Completed',
  },
  {
    'id': '11',
    'name': 'Isabella Cruz',
    'email': 'isabella.c@email.com',
    'phone': '0927-123-4567',
    'edd': 'Jul 8, 2025',
    'status': 'Active',
  },
  {
    'id': '12',
    'name': 'Carlos Mendoza',
    'email': 'carlos.m@email.com',
    'phone': '0928-234-5678',
    'edd': 'Mar 30, 2025',
    'status': 'Scheduled',
  },
];

// ── Legacy models (used by patient_detail_screen) ────────────
class PatientData {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String edd;
  final String status;
  final String initials;
  final String address;
  final String age;
  final String bloodType;
  final String emergencyContact;
  final String dob;
  final String gender;
  final String lastVisited;

  PatientData({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.edd,
    required this.status,
    this.address = '',
    this.age = '',
    this.bloodType = '',
    this.emergencyContact = '',
    this.dob = '',
    this.gender = '',
    this.lastVisited = '',
  }) : initials = name.split(' ').map((n) => n[0]).take(2).join();
}

/// Maps the Firestore [Patient] entity onto the view model used by the
/// patient detail and appointment screens. Keeping the view model avoids a
/// large UI rewrite while making those screens read the real selected patient
/// instead of the first row of the demo list.
PatientData patientDataFromPatient(Patient patient) {
  return PatientData(
    id: patient.id,
    name: patient.name.isEmpty ? 'Unnamed patient' : patient.name,
    email: patient.email,
    phone: patient.phone,
    edd: patient.edd == null
        ? '—'
        : DateFormat('MMM d, yyyy').format(patient.edd!),
    status: 'Active',
    address: patient.address,
    age: ageFromDob(patient.dob)?.toString() ?? '',
    bloodType: patient.bloodType,
    emergencyContact: patient.emergencyContact,
    dob: patient.dob,
    gender: patient.gender,
    lastVisited: patient.lastVisited == null
        ? ''
        : DateFormat('dd MMM yyyy').format(patient.lastVisited!),
  );
}

final patientsList = [
  PatientData(id: '1', name: 'Maria Santos', email: 'maria.santos@email.com', phone: '0917-123-4567', edd: 'Mar 15, 2025', status: 'Active', address: '123 Rizal Ave, Manila', age: '28', bloodType: 'O+', emergencyContact: '0917-000-1111', dob: '12 May 1996', gender: 'Female', lastVisited: '30 Apr 2025'),
  PatientData(id: '2', name: 'Juan Dela Cruz', email: 'juan.dc@email.com', phone: '0918-234-5678', edd: 'Apr 2, 2025', status: 'Scheduled', address: '456 Mabini St, Quezon City', age: '32', bloodType: 'A+', emergencyContact: '0918-000-2222', dob: '04 Sep 1992', gender: 'Male', lastVisited: '28 Apr 2025'),
  PatientData(id: '3', name: 'Ana Reyes', email: 'ana.reyes@email.com', phone: '0919-345-6789', edd: 'Feb 28, 2025', status: 'Completed', address: '789 Bonifacio Dr, Makati', age: '25', bloodType: 'B+', emergencyContact: '0919-000-3333', dob: '21 Jan 2000', gender: 'Female', lastVisited: '10 Mar 2025'),
  PatientData(id: '4', name: 'Jose Garcia', email: 'jose.g@email.com', phone: '0920-456-7890', edd: 'May 10, 2025', status: 'Active', address: '321 Aguinaldo Hwy, Cavite', age: '30', bloodType: 'AB+', emergencyContact: '0920-000-4444', dob: '17 Oct 1994', gender: 'Male', lastVisited: '29 Apr 2025'),
  PatientData(id: '5', name: 'Rosa Mendoza', email: 'rosa.m@email.com', phone: '0921-567-8901', edd: 'Jan 20, 2025', status: 'Cancelled', address: '654 Luna St, Pasig', age: '27', bloodType: 'O-', emergencyContact: '0921-000-5555', dob: '30 Jun 1997', gender: 'Female', lastVisited: '09 Feb 2025'),
  PatientData(id: '6', name: 'Pedro Cruz', email: 'pedro.c@email.com', phone: '0922-678-9012', edd: 'Jun 5, 2025', status: 'Scheduled', address: '987 Del Pilar, Taguig', age: '35', bloodType: 'A-', emergencyContact: '0922-000-6666', dob: '02 May 1990', gender: 'Male', lastVisited: '25 Apr 2025'),
  PatientData(id: '7', name: 'Elena Torres', email: 'elena.t@email.com', phone: '0923-789-0123', edd: 'Mar 22, 2025', status: 'Active', address: '147 Osmeña Blvd, Mandaluyong', age: '24', bloodType: 'B-', emergencyContact: '0923-000-7777', dob: '11 Nov 2000', gender: 'Female', lastVisited: '01 May 2025'),
  PatientData(id: '8', name: 'Miguel Santos', email: 'miguel.s@email.com', phone: '0924-890-1234', edd: 'Apr 18, 2025', status: 'Scheduled', address: '258 Rizal St, Manila', age: '29', bloodType: 'O+', emergencyContact: '0924-000-8888', dob: '23 Feb 1996', gender: 'Male', lastVisited: '27 Apr 2025'),
  PatientData(id: '9', name: 'Sofia Reyes', email: 'sofia.r@email.com', phone: '0925-901-2345', edd: 'May 30, 2025', status: 'Active', address: '369 Katipunan Ave, QC', age: '26', bloodType: 'AB-', emergencyContact: '0925-000-9999', dob: '08 Aug 1998', gender: 'Female', lastVisited: '30 Apr 2025'),
  PatientData(id: '10', name: 'David Lim', email: 'david.l@email.com', phone: '0926-012-3456', edd: 'Feb 14, 2025', status: 'Completed', address: '741 Shaw Blvd, Mandaluyong', age: '31', bloodType: 'A+', emergencyContact: '0926-000-0000', dob: '15 Mar 1994', gender: 'Male', lastVisited: '28 Feb 2025'),
  PatientData(id: '11', name: 'Isabella Cruz', email: 'isabella.c@email.com', phone: '0927-123-4567', edd: 'Jul 8, 2025', status: 'Active', address: '852 EDSA, Quezon City', age: '23', bloodType: 'O+', emergencyContact: '0927-000-1111', dob: '19 Dec 2001', gender: 'Female', lastVisited: '02 May 2025'),
  PatientData(id: '12', name: 'Carlos Mendoza', email: 'carlos.m@email.com', phone: '0928-234-5678', edd: 'Mar 30, 2025', status: 'Scheduled', address: '963 Commonwealth Ave, QC', age: '33', bloodType: 'B+', emergencyContact: '0928-000-2222', dob: '05 Jul 1992', gender: 'Male', lastVisited: '26 Apr 2025'),
];

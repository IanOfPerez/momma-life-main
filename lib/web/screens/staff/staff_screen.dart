import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/entities/staff_member.dart';
import 'package:mommolife/web/widgets/mommo_data_table.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';

/// Staff management screen.
///
/// Renders real staff from the `staff` collection via [staffProvider] (each
/// with its display role, e.g. Admin/Doctor/Nurse/Staff) merged with the
/// `staff`/`admin` user accounts from [staffUsersProvider] so everyone with
/// admin-system login access appears. Inviting a staff member creates the
/// login account (through the `inviteStaff` Cloud Function) and emails the
/// temporary password.
class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  String _roleFilter = 'All';
  String _statusFilter = 'All';

  static const _roles = ['All', 'Admin', 'Staff'];

  List<StaffMember> get _staffMembers =>
      ref.watch(staffProvider).valueOrNull ?? const <StaffMember>[];

  List<AppUser> get _staffUsers =>
      ref.watch(staffUsersProvider).valueOrNull ?? const <AppUser>[];

  List<Map<String, dynamic>> get _rows => _buildRows();

  List<Map<String, dynamic>> _buildRows() {
    final rows = <Map<String, dynamic>>[];
    final staffByEmail = <String, StaffMember>{};
    final staffByUserId = <String, StaffMember>{};
    for (final member in _staffMembers) {
      final email = member.email?.trim().toLowerCase();
      if (email != null && email.isNotEmpty) staffByEmail[email] = member;
      if (member.userId.isNotEmpty) staffByUserId[member.userId] = member;
    }
    for (final user in _staffUsers) {
      final email = user.email.trim().toLowerCase();
      final matchedMember = staffByEmail[email] ??
          (user.id.isNotEmpty ? staffByUserId[user.id] : null);
      rows.add(_userToStaffRow(user, matchedMember));
    }
    return rows;
  }

  List<Map<String, dynamic>> get _filteredStaff {
    return _rows.where((s) {
      final matchesRole = _roleFilter == 'All' || s['role'] == _roleFilter;
      final matchesStatus =
          _statusFilter == 'All' || s['status'] == _statusFilter;
      return matchesRole && matchesStatus;
    }).toList();
  }

  int _roleCount(String role) => _rows.where((s) => s['role'] == role).length;

  Map<String, dynamic> _userToStaffRow(AppUser user, [StaffMember? member]) => {
        'id': member?.id ?? user.id,
        'userId': user.id,
        'name': user.name.isNotEmpty ? user.name : (member?.name ?? ''),
        'email': user.email,
        'phone': member?.phone ?? '',
        'specialty': member?.specialty ?? '',
        'role': user.role == UserRole.admin ? 'Admin' : 'Staff',
        'status': user.active ? 'Active' : 'Inactive',
        'member': member,
      };

  void _viewStaff(Map<String, dynamic> staff) {
    _showStaffSheet(staff, isView: true);
  }

  void _editStaff(Map<String, dynamic> staff) {
    _showStaffSheet(staff, isView: false);
  }

  void _inviteStaff() {
    _showStaffSheet(null, isView: false, isAdd: true);
  }

  Future<void> _toggleStatus(Map<String, dynamic> staff) async {
    final isActive = staff['status'] == 'Active';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(isActive ? 'Deactivate Staff?' : 'Activate Staff?',
            style: GoogleFonts.fredoka(fontSize: 18, color: AdminColors.textPrimary)),
        content: Text(
          isActive
              ? 'Deactivating "${staff['name']}" will revoke their access to the admin system.'
              : 'Activate "${staff['name']}" to restore their access to the admin system.',
          style: GoogleFonts.nunito(fontSize: 14, color: AdminColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(isActive ? 'Deactivate' : 'Activate',
                style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isActive ? AdminColors.error : AdminColors.success)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final userId = staff['userId']?.toString() ?? '';
      final newActive = !isActive;
      if (userId.isNotEmpty) {
        await ref.read(usersRepositoryProvider).setUserActive(userId, newActive);
      }
      final member = staff['member'] as StaffMember?;
      if (member != null) {
        final updated = StaffMember(
          id: member.id,
          userId: member.userId,
          name: member.name,
          role: member.role,
          email: member.email,
          phone: member.phone,
          specialty: member.specialty,
          services: member.services,
          active: newActive,
        );
        await ref.read(staffRepositoryProvider).saveStaff(updated);
      }
    } catch (_) {
      // Ignore; the stream will not emit the change if the write failed.
    }
  }

  void _showStaffSheet(Map<String, dynamic>? staff, {required bool isView, bool isAdd = false}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _StaffSheet(
        staff: staff,
        isView: isView,
        isAdd: isAdd,
        onSave: (data) {
          Navigator.of(context).pop();
          if (isAdd) {
            _handleInvite(data);
          } else if (staff != null) {
            _saveEdited(staff, data);
          }
        },
      ),
    );
  }

  String _roleToFirestore(String displayRole) {
    return switch (displayRole) {
      'Admin' => 'admin',
      'Staff' => 'staff',
      _ => 'staff',
    };
  }

  Future<void> _saveEdited(Map<String, dynamic> row, Map<String, dynamic> data) async {
    try {
      final userId = row['userId']?.toString() ?? '';
      if (userId.isNotEmpty) {
        final usersRepo = ref.read(usersRepositoryProvider);
        await usersRepo.updateUserRole(userId, _roleToFirestore(data['role'].toString()));
        await usersRepo.updateUserProfile(userId,
          name: data['name'].toString(),
          phone: data['phone'].toString(),
        );
      }
      final member = row['member'] as StaffMember?;
      if (member != null) {
        final updated = StaffMember(
          id: member.id,
          userId: member.userId,
          name: data['name'].toString(),
          role: data['role'].toString(),
          email: data['email'].toString(),
          phone: data['phone'].toString(),
          specialty: data['specialty'].toString(),
          services: member.services,
          active: (data['status'] ?? 'Active') == 'Active',
        );
        await ref.read(staffRepositoryProvider).saveStaff(updated);
      }
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  Future<void> _handleInvite(Map<String, dynamic> data) async {
    final messenger = ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          const SnackBar(content: Text('Creating the staff account…')));

    final result = await ref.read(staffInviteServiceProvider).invite(
          name: data['name'].toString(),
          email: data['email'].toString(),
          role: data['role'].toString(),
          specialty: data['specialty'].toString(),
          phone: data['phone'].toString(),
        );

    // Record the staff doc so the new member appears in the staff list.
    final member = StaffMember(
      id: result.userId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      userId: result.userId ?? '',
      name: data['name'].toString(),
      role: data['role'].toString(),
      email: data['email'].toString(),
      phone: data['phone'].toString(),
      specialty: data['specialty'].toString(),
      active: true,
    );
    try {
      await ref.read(staffRepositoryProvider).saveStaff(member);
    } catch (_) {
      // The record is still shown locally; ignore write errors.
    }

    if (!mounted) return;
    messenger.hideCurrentSnackBar();

    if (result.emailSent) {
      messenger.showSnackBar(SnackBar(
          content:
              Text('Invite email with the login password sent to ${data['email']}.')));
    } else if (result.ok) {
      // Account was created; only the email delivery failed. Hand the
      // credentials to the admin so they can forward them.
      await _showCredentialsDialog(data: data, password: result.password!);
    } else if (result.password != null) {
      messenger.showSnackBar(const SnackBar(
          content: Text(
              'Staff saved, but the login account could not be created here. '
              'Configure the invite Cloud Function to email login credentials.')));
    }
  }

  Future<void> _showCredentialsDialog({
    required Map<String, dynamic> data,
    required String password,
  }) {
    final email = data['email'].toString();
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('Invite Credentials',
            style: GoogleFonts.fredoka(fontSize: 18, color: AdminColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The account was created, but the invite email could not be delivered. Share these credentials with ${data['name']} so they can log in.',
              style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textSecondary),
            ),
            const SizedBox(height: 14),
            _buildCredentialRow('Email', email),
            const SizedBox(height: 8),
            _buildCredentialRow('Password', password),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(
                  ClipboardData(text: 'Email: $email\nPassword: $password'));
              if (context.mounted) Navigator.pop(context);
            },
            child: Text('Copy & Close',
                style: GoogleFonts.nunito(
                    fontSize: 13, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close',
                style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textMuted)),
          ),
        ],
      ),
    );
  }

  Widget _buildCredentialRow(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AdminColors.pageBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminColors.border),
      ),
      child: Row(
        children: [
          Text('$label: ',
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AdminColors.textMuted)),
          Expanded(
            child: Text(value,
                style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.textPrimary),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: _buildStatsRow(),
        ),
        const SizedBox(height: 20),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildTable(),
          ),
        ),
      ],
    );
  }

  // ── Stats ──────────────────────────────────────────────────
  Widget _buildStatsRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cards = [
          _buildStatCard(
              icon: Icons.badge_outlined,
              label: 'Total Staff',
              value: '${_rows.length}',
              bg: const Color(0xFFF8ECE9),
              fg: AdminColors.primary),
          _buildStatCard(
              icon: Icons.admin_panel_settings_outlined,
              label: 'Admins',
              value: '${_roleCount('Admin')}',
              bg: const Color(0xFFF3E8FF),
              fg: const Color(0xFF9333EA)),
          _buildStatCard(
              icon: Icons.badge_outlined,
              label: 'Staff',
              value: '${_roleCount('Staff')}',
              bg: const Color(0xFFE8F0FE),
              fg: AdminColors.chartBlue),
        ];

        if (constraints.maxWidth > 700) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [for (final card in cards) SizedBox(width: 180, child: card)],
        );
      },
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: GoogleFonts.fredoka(
                        fontSize: 20, fontWeight: FontWeight.w700, color: AdminColors.textPrimary)),
                Text(label,
                    style: GoogleFonts.nunito(fontSize: 11, color: AdminColors.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Staff table ────────────────────────────────────────────
  Widget _buildTable() {
    return MommoDataTable(
      showSearch: true,
      searchHint: 'Search staff...',
      header: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Staffs',
              style: GoogleFonts.fredoka(fontSize: 24, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
        ],
      ),
      toolbar: [
        _buildRoleFilter(),
        const SizedBox(width: 8),
        _buildStatusFilter(),
        const SizedBox(width: 8),
        ElevatedButton.icon(
          onPressed: _inviteStaff,
          icon: const Icon(Icons.person_add_alt_1, size: 16),
          label: const Text('Invite Staff'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
      columns: [
        MommoTableColumn(
          label: 'Staff',
          sortKey: 'name',
          flex: 3,
          sortable: true,
          cellBuilder: (row, value) => _buildStaffCell(row),
        ),
        const MommoTableColumn(label: 'Email', sortKey: 'email', flex: 3, sortable: true),
        MommoTableColumn(
          label: 'Role',
          sortKey: 'role',
          flex: 2,
          sortable: true,
          cellBuilder: (row, value) => _buildRoleBadge(value.toString()),
        ),
        const MommoTableColumn(label: 'Specialty', sortKey: 'specialty', flex: 2, sortable: true),
        MommoTableColumn(
          label: 'Status',
          sortKey: 'status',
          flex: 1,
          sortable: true,
          cellBuilder: (row, value) => _buildStatusBadge(value.toString()),
        ),
        const MommoTableColumn(label: 'Actions', sortKey: 'actions', width: 100),
      ],
      rows: _filteredStaff,
      onRowTap: (row) => _viewStaff(row),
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
        PopupMenuItem(
          value: 'status',
          child: Row(children: [
            Icon(row['status'] == 'Active' ? Icons.person_off_outlined : Icons.person_add_alt,
                size: 16, color: row['status'] == 'Active' ? AdminColors.error : AdminColors.success),
            const SizedBox(width: 8),
            Text(row['status'] == 'Active' ? 'Deactivate' : 'Activate',
                style: TextStyle(
                    color: row['status'] == 'Active' ? AdminColors.error : AdminColors.success)),
          ]),
        ),
      ],
      onRowAction: (row, action) {
        switch (action) {
          case 'view':
            _viewStaff(row);
            break;
          case 'edit':
            _editStaff(row);
            break;
          case 'status':
            _toggleStatus(row);
            break;
        }
      },
      emptyStateMessage: 'No staff found',
    );
  }

  Widget _buildRoleFilter() {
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
          value: _roleFilter,
          isDense: true,
          isExpanded: true,
          style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textSecondary),
          items: _roles.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _roleFilter = v);
          },
        ),
      ),
    );
  }

  Widget _buildStatusFilter() {
    return Container(
      height: 38,
      width: 140,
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
          style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textSecondary),
          items: ['All', 'Active', 'Inactive']
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _statusFilter = v);
          },
        ),
      ),
    );
  }

  Widget _buildStaffCell(Map<String, dynamic> row) {
    final name = row['name'].toString();
    final initials = name
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((n) => n[0])
        .take(2)
        .join()
        .toUpperCase();

    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AdminColors.accentPink,
          child: Text(initials,
              style: GoogleFonts.nunito(
                  fontSize: 12, fontWeight: FontWeight.w800, color: AdminColors.primary)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: GoogleFonts.nunito(
                      fontSize: 13, fontWeight: FontWeight.w700, color: AdminColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 1),
              Text('#ID ${row['id']}',
                  style: GoogleFonts.nunito(fontSize: 10, color: AdminColors.textLight)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRoleBadge(String role) {
    return switch (role) {
      'Admin' => Badge(
          label: role,
          backgroundColor: const Color(0xFFF3E8FF),
          foregroundColor: const Color(0xFF9333EA),
        ),
      'Staff' => Badge(
          label: role,
          backgroundColor: const Color(0xFFE8F0FE),
          foregroundColor: const Color(0xFF475569),
        ),
      _ => Badge(
          label: role,
          backgroundColor: AdminColors.pageBg,
          foregroundColor: AdminColors.textMuted,
        ),
    };
  }

  Widget _buildStatusBadge(String status) {
    final isActive = status == 'Active';
    return Badge(
      label: status,
      backgroundColor: isActive ? AdminColors.successBg : AdminColors.pageBg,
      foregroundColor: isActive ? AdminColors.success : AdminColors.textMuted,
    );
  }
}

// ── Staff Sheet ────────────────────────────────────────────
class _StaffSheet extends StatefulWidget {
  final Map<String, dynamic>? staff;
  final bool isView;
  final bool isAdd;
  final ValueChanged<Map<String, dynamic>> onSave;

  const _StaffSheet({this.staff, required this.isView, this.isAdd = false, required this.onSave});

  @override
  State<_StaffSheet> createState() => _StaffSheetState();
}

class _StaffSheetState extends State<_StaffSheet> {
  static const _roles = ['Admin', 'Staff'];

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _specialtyController;
  late String _role;
  late String _status;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.staff?['name'] ?? '');
    _emailController = TextEditingController(text: widget.staff?['email'] ?? '');
    _phoneController = TextEditingController(text: widget.staff?['phone'] ?? '');
    _specialtyController =
        TextEditingController(text: widget.staff?['specialty'] ?? '');
    _role = widget.staff?['role'] ?? 'Staff';
    _status = widget.staff?['status'] ?? 'Active';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _specialtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = widget.isView && !widget.isAdd;
    final title = widget.isAdd ? 'Invite Staff' : widget.isView ? 'Staff Details' : 'Edit Staff';

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: AdminColors.divider, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title,
                      style: GoogleFonts.fredoka(
                          fontSize: 20, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 20),
                      color: AdminColors.textMuted),
                ],
              ),
            ),
            const Divider(height: 1, color: AdminColors.divider),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                child: readOnly ? _buildViewMode() : _buildEditMode(),
              ),
            ),
            if (!readOnly)
              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      if (_nameController.text.trim().isEmpty ||
                          !_emailController.text.contains('@')) {
                        return;
                      }
                      widget.onSave({
                        'name': _nameController.text.trim(),
                        'email': _emailController.text.trim(),
                        'phone': _phoneController.text.trim(),
                        'specialty': _specialtyController.text.trim(),
                        'role': _role,
                        'status': _status,
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(widget.isAdd ? 'Send Invite' : 'Save Changes',
                        style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewMode() {
    final name = _nameController.text;
    final initials = name
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((n) => n[0])
        .take(2)
        .join()
        .toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AdminColors.accentPink,
              child: Text(initials,
                  style: GoogleFonts.nunito(
                      fontSize: 18, fontWeight: FontWeight.w800, color: AdminColors.primary)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: GoogleFonts.nunito(
                          fontSize: 16, fontWeight: FontWeight.w700, color: AdminColors.textPrimary)),
                  Text(_role,
                      style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: _buildInfoCard('Role', _role)),
            const SizedBox(width: 12),
            Expanded(child: _buildInfoCard('Status', _status)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildInfoCard('Phone', _phoneController.text)),
            const SizedBox(width: 12),
            Expanded(child: _buildInfoCard('Email', _emailController.text)),
          ],
        ),
        if (_specialtyController.text.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildInfoCard('Specialty', _specialtyController.text),
        ],
        const SizedBox(height: 12),
        _buildAccessCard(name),
      ],
    );
  }

  Widget _buildAccessCard(String name) {
    final isAdmin = _role == 'Admin';
    final sections = [
      ('Dashboard', true),
      ('Patients', !isAdmin),
      ('Appointments', !isAdmin),
      ('Articles & Content', !isAdmin),
      ('Users & Staff', isAdmin),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AdminColors.pageBg, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ACCESS', style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
          const SizedBox(height: 8),
          ...sections.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(s.$2 ? Icons.check_circle : Icons.remove_circle_outline,
                        size: 14, color: s.$2 ? AdminColors.success : AdminColors.textLight),
                    const SizedBox(width: 8),
                    Expanded(child: Text(s.$1, style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textSecondary))),
                    if (s.$2)
                      Text('Allowed', style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w700, color: AdminColors.success))
                    else
                      Text('Restricted', style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w700, color: AdminColors.textLight)),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AdminColors.pageBg, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(value,
              style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: AdminColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _buildEditMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField('Full Name', _nameController, 'e.g. Dr. Juan Dela Cruz'),
        const SizedBox(height: 16),
        _buildField('Email', _emailController, 'e.g. juan.dc@telewik.com'),
        const SizedBox(height: 16),
        _buildField('Phone', _phoneController, 'e.g. 0917-123-4567'),
        const SizedBox(height: 16),
        _buildField('Specialty / License', _specialtyController, 'e.g. RM, BSM, General Obstetrics'),
        const SizedBox(height: 16),
        _buildDropdown('Role', _role, _roles, (v) => setState(() => _role = v)),
        const SizedBox(height: 16),
        _buildDropdown('Status', _status, ['Active', 'Inactive'], (v) => setState(() => _status = v)),
      ],
    );
  }

  Widget _buildField(String label, TextEditingController controller, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.nunito(color: AdminColors.textLight, fontSize: 13),
            filled: true,
            fillColor: AdminColors.pageBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AdminColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AdminColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AdminColors.primary),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AdminColors.pageBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              isDense: true,
              style: GoogleFonts.nunito(fontSize: 14, color: AdminColors.textPrimary),
              items: items
                  .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}
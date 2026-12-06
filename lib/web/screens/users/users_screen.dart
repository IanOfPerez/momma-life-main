import 'package:flutter/material.dart' hide Badge;
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/web/widgets/mommo_data_table.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  String _statusFilter = 'All';
  String _roleFilter = 'All';

  List<Map<String, dynamic>> get _filteredUsers {
    return _usersData.where((u) {
      final matchesStatus =
          _statusFilter == 'All' || u['status'] == _statusFilter;
      final matchesRole =
          _roleFilter == 'All' || u['role'] == _roleFilter;
      return matchesStatus && matchesRole;
    }).toList();
  }

  void _viewUser(Map<String, dynamic> user) {
    _showUserDetail(user, isEdit: false);
  }

  void _editUser(Map<String, dynamic> user) {
    _showUserDetail(user, isEdit: true);
  }

  void _addUser() {
    _showAddUserDialog();
  }

  void _showUserDetail(Map<String, dynamic> user, {required bool isEdit}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _UserDetailSheet(
        user: user,
        isEdit: isEdit,
        onSave: (updated) {
          setState(() {
            final index = _usersData.indexWhere((u) => u['id'] == user['id']);
            if (index != -1) _usersData[index] = updated;
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showAddUserDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _UserDetailSheet(
        user: null,
        isEdit: true,
        isAdd: true,
        onSave: (newUser) {
          setState(() {
            _usersData.add(newUser);
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  void _deleteUser(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('Delete User',
            style: GoogleFonts.fredoka(
                fontSize: 18, color: AdminColors.textPrimary)),
        content: Text(
            'Are you sure you want to delete ${user['name']}?',
            style: GoogleFonts.nunito(
                fontSize: 14, color: AdminColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.nunito(
                    fontSize: 13, color: AdminColors.textMuted)),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _usersData.removeWhere((u) => u['id'] == user['id']);
              });
              Navigator.pop(context);
            },
            child: Text('Delete',
                style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: MommoDataTable(
        showSearch: true,
        searchHint: 'Search users...',
        header: Text('Users',
            style: GoogleFonts.fredoka(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AdminColors.textPrimary)),
        toolbar: [
          _buildRoleFilter(),
          const SizedBox(width: 8),
          _buildStatusFilter(),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: _addUser,
            icon: const Icon(Icons.person_add, size: 16),
            label: const Text('Add User'),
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
        columns: [
          const MommoTableColumn(
              label: 'User', sortKey: 'name', flex: 3, sortable: true),
          const MommoTableColumn(
              label: 'Email', sortKey: 'email', flex: 3, sortable: true),
          const MommoTableColumn(
              label: 'Role', sortKey: 'role', flex: 1, sortable: true),
          const MommoTableColumn(
              label: 'Phone', sortKey: 'phone', flex: 2),
          MommoTableColumn(
            label: 'Status',
            sortKey: 'status',
            flex: 1,
            sortable: true,
            cellBuilder: (row, value) => _buildStatusBadge(value.toString()),
          ),
          const MommoTableColumn(
              label: 'Actions', sortKey: 'actions', width: 100),
        ],
        rows: _filteredUsers,
        onRowTap: (row) => _viewUser(row),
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
              value: 'delete',
              child: Row(children: [
                Icon(Icons.delete_outline, size: 16, color: Colors.red),
                SizedBox(width: 8),
                Text('Delete', style: TextStyle(color: Colors.red))
              ])),
        ],
        onRowAction: (row, action) {
          switch (action) {
            case 'view':
              _viewUser(row);
              break;
            case 'edit':
              _editUser(row);
              break;
            case 'delete':
              _deleteUser(row);
              break;
          }
        },
        emptyStateMessage: 'No users found',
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
          style: GoogleFonts.nunito(
              fontSize: 13, color: AdminColors.textSecondary),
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
          style: GoogleFonts.nunito(
              fontSize: 13, color: AdminColors.textSecondary),
          items: ['All', 'Admin', 'Staff']
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _roleFilter = v);
          },
        ),
      ),
    );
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

// ── User Detail / Edit Sheet ─────────────────────────────────
class _UserDetailSheet extends StatefulWidget {
  final Map<String, dynamic>? user;
  final bool isEdit;
  final bool isAdd;
  final ValueChanged<Map<String, dynamic>> onSave;

  const _UserDetailSheet({
    this.user,
    this.isEdit = false,
    this.isAdd = false,
    required this.onSave,
  });

  @override
  State<_UserDetailSheet> createState() => _UserDetailSheetState();
}

class _UserDetailSheetState extends State<_UserDetailSheet> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late String _role;
  late String _status;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.user?['name'] ?? '');
    _emailController =
        TextEditingController(text: widget.user?['email'] ?? '');
    _phoneController =
        TextEditingController(text: widget.user?['phone'] ?? '');
    _role = widget.user?['role'] ?? 'Staff';
    _status = widget.user?['status'] ?? 'Active';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isRead = widget.isEdit == false && widget.isAdd == false;
    final title = widget.isAdd
        ? 'Add User'
        : widget.isEdit
            ? 'Edit User'
            : 'User Details';

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.9,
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
              decoration: BoxDecoration(
                color: AdminColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title,
                      style: GoogleFonts.fredoka(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AdminColors.textPrimary)),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                    color: AdminColors.textMuted,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AdminColors.divider),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField('Full Name', _nameController, isRead),
                    const SizedBox(height: 16),
                    _buildTextField('Email', _emailController, isRead),
                    const SizedBox(height: 16),
                    _buildTextField('Phone', _phoneController, isRead),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildDropdown('Role', _role,
                              ['Admin', 'Staff'], isRead,
                              (v) => setState(() => _role = v)),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildDropdown('Status', _status,
                              ['Active', 'Inactive'], isRead,
                              (v) => setState(() => _status = v)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (!isRead)
              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      final newUser = {
                        'id': widget.user?['id'] ??
                            DateTime.now().millisecondsSinceEpoch.toString(),
                        'name': _nameController.text,
                        'email': _emailController.text,
                        'phone': _phoneController.text,
                        'role': _role,
                        'status': _status,
                      };
                      widget.onSave(newUser);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(widget.isAdd ? 'Add User' : 'Save Changes',
                        style: GoogleFonts.nunito(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
      String label, TextEditingController controller, bool readOnly) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminColors.textMuted)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          readOnly: readOnly,
          style: GoogleFonts.nunito(
              fontSize: 14, color: AdminColors.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: readOnly ? AdminColors.pageBg : AdminColors.cardBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: readOnly ? Colors.transparent : AdminColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AdminColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AdminColors.primary),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items,
      bool readOnly, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminColors.textMuted)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: readOnly ? AdminColors.pageBg : AdminColors.cardBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: readOnly ? Colors.transparent : AdminColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              isDense: true,
              style: GoogleFonts.nunito(
                  fontSize: 14, color: AdminColors.textPrimary),
              items: items
                  .map((item) =>
                      DropdownMenuItem(value: item, child: Text(item)))
                  .toList(),
              onChanged: readOnly ? null : (v) => onChanged(v!),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Data ────────────────────────────────────────────────────
final List<Map<String, dynamic>> _usersData = [
  {
    'id': '1',
    'name': 'Dr. Ana Santos',
    'email': 'ana.santos@telewik.com',
    'phone': '0917-100-0001',
    'role': 'Doctor',
    'status': 'Active',
  },
  {
    'id': '2',
    'name': 'Dr. Maria Reyes',
    'email': 'maria.reyes@telewik.com',
    'phone': '0917-100-0002',
    'role': 'Doctor',
    'status': 'Active',
  },
  {
    'id': '3',
    'name': 'Dr. Jose Lim',
    'email': 'jose.lim@telewik.com',
    'phone': '0917-100-0003',
    'role': 'Doctor',
    'status': 'Active',
  },
  {
    'id': '4',
    'name': 'Nurse Joy Bautista',
    'email': 'joy.bautista@telewik.com',
    'phone': '0917-100-0004',
    'role': 'Nurse',
    'status': 'Active',
  },
  {
    'id': '5',
    'name': 'Nurse Karen Villanueva',
    'email': 'karen.v@telewik.com',
    'phone': '0917-100-0005',
    'role': 'Nurse',
    'status': 'Active',
  },
  {
    'id': '6',
    'name': 'Admin Eriane Faith',
    'email': 'eriane.faith@telewik.com',
    'phone': '0917-100-0006',
    'role': 'Admin',
    'status': 'Active',
  },
  {
    'id': '7',
    'name': 'Staff Romeo Delgado',
    'email': 'romeo.d@telewik.com',
    'phone': '0917-100-0007',
    'role': 'Staff',
    'status': 'Inactive',
  },
  {
    'id': '8',
    'name': 'Nurse Patricia Cruz',
    'email': 'patricia.c@telewik.com',
    'phone': '0917-100-0008',
    'role': 'Nurse',
    'status': 'Active',
  },
  {
    'id': '9',
    'name': 'Staff Angela Torres',
    'email': 'angela.t@telewik.com',
    'phone': '0917-100-0009',
    'role': 'Staff',
    'status': 'Active',
  },
  {
    'id': '10',
    'name': 'Dr. Sofia Mendoza',
    'email': 'sofia.m@telewik.com',
    'phone': '0917-100-0010',
    'role': 'Doctor',
    'status': 'Inactive',
  },
];

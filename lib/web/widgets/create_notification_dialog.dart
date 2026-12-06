import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/entities/patient.dart';

class _RecipientUser {
  final String id;
  final String name;
  final String roleLabel;

  const _RecipientUser({
    required this.id,
    required this.name,
    required this.roleLabel,
  });
}

Future<void> showCreateNotificationDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (_) => const CreateNotificationDialog(),
  );
}

class CreateNotificationDialog extends ConsumerStatefulWidget {
  const CreateNotificationDialog({super.key});

  @override
  ConsumerState<CreateNotificationDialog> createState() =>
      _CreateNotificationDialogState();
}

class _CreateNotificationDialogState
    extends ConsumerState<CreateNotificationDialog> {
  static const _typeOptions = ['appointment', 'system', 'lab', 'event', 'message'];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  String? _selectedType;
  String? _selectedRecipientId;
  bool _sendToAll = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final patients = ref.watch(patientsProvider).valueOrNull ?? [];
    final staffUsers = ref.watch(staffUsersProvider).valueOrNull ?? [];
    final allUsers = _buildRecipientList(patients, staffUsers);

    return Dialog(
      backgroundColor: AdminColors.cardBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AdminColors.cardBorder),
      ),
      child: SizedBox(
        width: 520,
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            _buildHeader(),
            const Divider(height: 1, color: AdminColors.divider),
            Expanded(child: _buildForm(allUsers)),
            _buildFooter(allUsers),
          ],
        ),
      ),
    );
  }

  List<_RecipientUser> _buildRecipientList(
      List<Patient> patients, List<AppUser> staffUsers) {
    final result = <_RecipientUser>[];
    for (final p in patients) {
      result.add(_RecipientUser(id: p.id, name: p.name, roleLabel: 'Patient'));
    }
    for (final s in staffUsers) {
      result.add(_RecipientUser(
          id: s.id,
          name: s.name.isNotEmpty ? s.name : s.email,
          roleLabel: s.role.name));
    }
    return result;
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 18, 16, 18),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AdminColors.accentPink,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.notifications_active,
                size: 20, color: AdminColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Create Notification',
                style: GoogleFonts.fredoka(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.primary)),
          ),
          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, size: 20, color: AdminColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(List<_RecipientUser> allUsers) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AdminColors.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              foregroundColor: AdminColors.textSecondary,
              side: const BorderSide(color: AdminColors.cardBorder),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              textStyle: GoogleFonts.nunito(
                  fontSize: 13, fontWeight: FontWeight.w600),
            ),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.send, size: 16),
            label: const Text('Send Notification'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              textStyle: GoogleFonts.nunito(
                  fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(List<_RecipientUser> allUsers) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Recipient'),
            const SizedBox(height: 12),
            _buildSendToAllSwitch(),
            const SizedBox(height: 12),
            if (!_sendToAll) _buildRecipientDropdown(allUsers),
            const SizedBox(height: 24),
            _sectionTitle('Notification Details'),
            const SizedBox(height: 12),
            _buildTypeDropdown(),
            const SizedBox(height: 14),
            _buildTextField(_titleController, 'Title', required: true),
            const SizedBox(height: 14),
            _buildTextField(_bodyController, 'Body', required: true, maxLines: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildSendToAllSwitch() {
    return Row(
      children: [
        Switch(
          value: _sendToAll,
          onChanged: (v) => setState(() {
            _sendToAll = v;
            if (v) _selectedRecipientId = null;
          }),
          activeThumbColor: AdminColors.primary,
        ),
        const SizedBox(width: 10),
        Text(
          'Send to all users',
          style: GoogleFonts.nunito(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AdminColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildRecipientDropdown(List<_RecipientUser> allUsers) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Select Recipient', required: true),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedRecipientId,
              isExpanded: true,
              hint: Text('Select user',
                  style: GoogleFonts.nunito(
                      fontSize: 13, color: AdminColors.textLight)),
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AdminColors.textPrimary),
              icon: const Icon(Icons.expand_more,
                  size: 18, color: AdminColors.textMuted),
              items: allUsers
                  .map((u) => DropdownMenuItem(
                        value: u.id,
                        child: Text(
                          '${u.name.isNotEmpty ? u.name : "Unknown"} (${u.roleLabel})',
                          style: GoogleFonts.nunito(fontSize: 12),
                        ),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _selectedRecipientId = v),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Notification Type', required: true),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedType,
              isExpanded: true,
              hint: Text('Select type',
                  style: GoogleFonts.nunito(
                      fontSize: 13, color: AdminColors.textLight)),
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AdminColors.textPrimary),
              icon: const Icon(Icons.expand_more,
                  size: 18, color: AdminColors.textMuted),
              items: _typeOptions
                  .map((t) => DropdownMenuItem(
                        value: t,
                        child: Text(t[0].toUpperCase() + t.substring(1)),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _selectedType = v),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(text,
        style: GoogleFonts.fredoka(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AdminColors.primary));
  }

  Widget _fieldLabel(String label, {bool required = false}) {
    return Row(
      children: [
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminColors.textSecondary)),
        if (required) ...[
          const SizedBox(width: 2),
          Text('*', style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.error)),
        ],
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    bool required = false,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label, required: required),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: required
              ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
              : null,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: AdminColors.cardBg,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AdminColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  const BorderSide(color: AdminColors.primary, width: 1.4),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AdminColors.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  const BorderSide(color: AdminColors.error, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text('Please fill in the required fields.')));
      return;
    }
    if (!_sendToAll && _selectedRecipientId == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text('Please select a recipient or enable "Send to all".')));
      return;
    }
    if (_selectedType == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text('Please select a notification type.')));
      return;
    }

    final repo = ref.read(notificationsRepositoryProvider);
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    final type = _selectedType!;

    if (_sendToAll) {
      final patients = ref.read(patientsProvider).valueOrNull ?? [];
      final staffUsers = ref.read(staffUsersProvider).valueOrNull ?? [];
      final allRecipients = _buildRecipientList(patients, staffUsers);
      for (final user in allRecipients) {
        repo.createNotification(
          userId: user.id,
          title: title,
          body: body,
          type: type,
        );
      }
    } else {
      repo.createNotification(
        userId: _selectedRecipientId!,
        title: title,
        body: body,
        type: type,
      );
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(_sendToAll
              ? 'Notification sent to all users'
              : 'Notification sent'),
          backgroundColor: AdminColors.success,
        ),
      );
  }
}

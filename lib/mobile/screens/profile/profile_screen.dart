import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/entities/pregnancy.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _editing = false;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final user =
        currentUser ?? AppUser(id: '', email: '', name: '', role: UserRole.patient);
    final patient = ref.watch(currentPatientProvider).valueOrNull;
    final pregnancy = ref.watch(currentPregnancyProvider).valueOrNull;

    if (_editing && _phoneController.text.isEmpty && (patient?.phone.isNotEmpty ?? false)) {
      _phoneController.text = patient!.phone;
      _addressController.text = patient.address;
    }

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.warmBrown,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Profile',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  _getInitials(user.name),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              user.name.isNotEmpty ? user.name : 'User',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              user.email.isNotEmpty ? user.email : 'No email',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            _buildSummaryTiles(pregnancy),
            const SizedBox(height: 24),
            _buildSection('Personal Information', [
              _buildReadOnlyRow(Icons.person_outline, 'Full Name',
                  user.name.isNotEmpty ? user.name : 'Not set'),
              _buildReadOnlyRow(
                  Icons.email_outlined, 'Email', user.email.isNotEmpty ? user.email : 'Not set'),
              const Divider(height: 20),
              _buildEditableRow(Icons.phone_outlined, 'Phone', _phoneController,
                  initialValue: patient?.phone),
              _buildEditableRow(Icons.home_outlined, 'Address', _addressController,
                  initialValue: patient?.address),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (_editing) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : _cancelEdit,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.dustyRose),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text('Cancel',
                            style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.coral,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                        ),
                        child: Text(_saving ? 'Saving...' : 'Save',
                            style: GoogleFonts.inter(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ] else
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => setState(() {
                          _editing = true;
                          _phoneController.text = patient?.phone ?? '';
                          _addressController.text = patient?.address ?? '';
                        }),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: Text('Edit Contact Info',
                            style: GoogleFonts.inter(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.warmBrown,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                        ),
                      ),
                    ),
                ],
              ),
            ]),
            const SizedBox(height: 24),
            _buildPregnancySection(pregnancy, patient),
            const SizedBox(height: 24),
            _buildChangePasswordButton(context, ref),
            const SizedBox(height: 12),
            _buildLogoutButton(context, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryTiles(Pregnancy? pregnancy) {
    final weeks = pregnancy?.startDate != null
        ? DateTime.now().difference(pregnancy!.startDate!).inDays ~/ 7
        : null;
    final dueDate = pregnancy?.edd != null
        ? DateFormat('MMM d, yyyy').format(pregnancy!.edd!)
        : '—';
    final lastPeriod = pregnancy?.startDate != null
        ? DateFormat('MMM d, yyyy').format(pregnancy!.startDate!)
        : '—';

    return Row(
      children: [
        Expanded(
          child: _summaryTile(
            icon: Icons.pregnant_woman_outlined,
            label: 'Week',
            value: weeks == null ? '—' : '$weeks',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _summaryTile(
            icon: Icons.event_outlined,
            label: 'Due Date',
            value: dueDate,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _summaryTile(
            icon: Icons.calendar_month_outlined,
            label: 'Last Period',
            value: lastPeriod,
          ),
        ),
      ],
    );
  }

  Widget _summaryTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPregnancySection(Pregnancy? pregnancy, Patient? patient) {
    if (pregnancy == null) {
      return _buildSection('Pregnancy Details', [
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'No active pregnancy',
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppColors.textMuted),
            ),
          ),
        ),
      ]);
    }

    final weeks = pregnancy.startDate != null
        ? DateTime.now().difference(pregnancy.startDate!).inDays ~/ 7
        : null;
    final eddFormatted = pregnancy.edd != null
        ? DateFormat('MMM d, yyyy').format(pregnancy.edd!)
        : 'Not set';
    final startDateFormatted = pregnancy.startDate != null
        ? DateFormat('MMM d, yyyy').format(pregnancy.startDate!)
        : 'Not set';
    final riskLabel = pregnancy.riskLevel != null
        ? pregnancy.riskLevel![0].toUpperCase() + pregnancy.riskLevel!.substring(1)
        : 'Not assessed';
    final riskColor = pregnancy.riskLevel == 'high'
        ? Colors.red
        : pregnancy.riskLevel == 'medium'
            ? Colors.orange
            : AppColors.primary;

    return _buildSection('Pregnancy Details', [
      _buildInfoRow(Icons.flag_outlined, 'Status', pregnancy.status.name[0].toUpperCase() + pregnancy.status.name.substring(1)),
      const Divider(height: 20),
      _buildInfoRow(Icons.play_arrow_outlined, 'Start Date', startDateFormatted),
      _buildInfoRow(Icons.event_outlined, 'Due Date (EDD)', eddFormatted),
      if (weeks != null) ...[
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.blush.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.child_care_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                '$weeks weeks',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 12),
      _buildInfoRow(Icons.warning_amber_outlined, 'Risk Level', riskLabel,
          valueColor: riskColor),
    ]);
  }

  Widget _buildInfoRow(IconData icon, String label, String value,
      {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                      fontSize: 11, color: AppColors.textMuted),
                ),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildReadOnlyRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                      fontSize: 11, color: AppColors.textMuted),
                ),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableRow(
      IconData icon, String label, TextEditingController controller,
      {String? initialValue}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                      fontSize: 11, color: AppColors.textMuted),
                ),
                if (_editing)
                  TextField(
                    controller: controller,
                    style: GoogleFonts.inter(
                        fontSize: 13, color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Enter $label',
                      hintStyle: GoogleFonts.inter(
                          fontSize: 12, color: AppColors.textMuted),
                      isDense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
                      border: const UnderlineInputBorder(
                          borderSide: BorderSide(color: AppColors.dustyRose)),
                      enabledBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: AppColors.dustyRose)),
                      focusedBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: AppColors.primary, width: 2)),
                    ),
                  )
                else
                  Text(
                    initialValue?.isNotEmpty ?? false ? initialValue! : 'Not set',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _cancelEdit() {
    setState(() {
      _editing = false;
      _phoneController.clear();
      _addressController.clear();
    });
  }

  Future<void> _saveProfile() async {
    final patientId = ref.read(mobilePatientIdProvider);
    if (patientId.isEmpty) return;

    setState(() => _saving = true);

    final data = <String, dynamic>{};
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();
    if (phone.isNotEmpty) data['phone'] = phone;
    if (address.isNotEmpty) data['address'] = address;

    if (data.isNotEmpty) {
      await ref.read(usersRepositoryProvider).updatePatientField(patientId, data);
    }

    setState(() {
      _saving = false;
      _editing = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }

  Widget _buildChangePasswordButton(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _showChangePasswordDialog,
        icon: const Icon(Icons.lock_outline, size: 18),
        label: Text(
          'Change Password',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.warmBrown,
          side: const BorderSide(color: AppColors.dustyRose),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var saving = false;
    var obscureCurrent = true;
    var obscureNew = true;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
            'Change Password',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentCtrl,
                  obscureText: obscureCurrent,
                  decoration: InputDecoration(
                    labelText: 'Current password',
                    suffixIcon: IconButton(
                      icon: Icon(obscureCurrent
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () => setDialogState(
                          () => obscureCurrent = !obscureCurrent),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newCtrl,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'New password',
                    suffixIcon: IconButton(
                      icon: Icon(obscureNew
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () =>
                          setDialogState(() => obscureNew = !obscureNew),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Use at least 6 characters. Your clinic-issued temporary password is replaced immediately.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final current = currentCtrl.text;
                      final next = newCtrl.text;
                      final confirm = confirmCtrl.text;
                      if (next.length < 6) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'The new password must be at least 6 characters.')),
                        );
                        return;
                      }
                      if (next != confirm) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('The new passwords do not match.')),
                        );
                        return;
                      }
                      setDialogState(() => saving = true);
                      try {
                        await ref
                            .read(authServiceProvider)
                            .changePassword(
                              currentPassword: current,
                              newPassword: next,
                            );
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Password changed successfully.')),
                        );
                      } on StateError catch (e) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() => saving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(e.message)),
                        );
                      } catch (_) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() => saving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Could not change the password. Please try again.')),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Change Password'),
            ),
          ],
        ),
      ),
    );

    currentCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

  Widget _buildLogoutButton(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () async {
          final authService = ref.read(authServiceProvider);
          await authService.logout();
          if (context.mounted) {
            Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
          }
        },
        icon: const Icon(Icons.logout, size: 18),
        label: Text(
          'Logout',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
      ),
    );
  }
}

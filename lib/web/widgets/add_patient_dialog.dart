import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/entities/pregnancy.dart';
import 'package:mommolife/domain/entities/staff_member.dart';
import 'package:mommolife/web/widgets/ui/themed_switch.dart';

/// Default login password seeded into the account for a newly registered
/// patient (mirrors the staff invite flow). The clinic forwards this to the
/// patient; they change it after their first sign in.
const kDefaultPatientPassword = 'MommaLife2026!';

/// Result of a completed "Add New Patient" form.
class NewPatientData {
  final Patient patient;
  final Pregnancy? pregnancy;
  final String password;

  const NewPatientData({
    required this.patient,
    this.pregnancy,
    this.password = kDefaultPatientPassword,
  });
}

/// Opens the "Add New Patient" modal. Resolves to the filled-in [NewPatientData]
/// when the admin confirms, or `null` when cancelled.
Future<NewPatientData?> showAddPatientDialog(BuildContext context) {
  return showDialog<NewPatientData>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (_) => const AddPatientDialog(),
  );
}

/// Themed "Add New Patient" modal: Patient Information, Address Information,
/// Emergency Contact, plus an optional Pregnancy section revealed by a switch.
class AddPatientDialog extends ConsumerStatefulWidget {
  const AddPatientDialog({super.key});

  @override
  ConsumerState<AddPatientDialog> createState() => _AddPatientDialogState();
}

class _AddPatientDialogState extends ConsumerState<AddPatientDialog> {
  static const _genderOptions = ['Female', 'Male', 'Other'];
  static const _bloodTypeOptions = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];
  static const _statusOptions = ['Active', 'Inactive', 'Pending'];
  static const _riskOptions = ['Low', 'Medium', 'High'];
  static const _fallbackDoctors = ['Dr. Sarah Jenkins', 'Dr. Robert Chen', 'Dr. Maria Santos'];

  final _formKey = GlobalKey<FormState>();

  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address1 = TextEditingController();
  final _address2 = TextEditingController();
  final _emergencyFirstName = TextEditingController();
  final _emergencyLastName = TextEditingController();
  final _emergencyPhone = TextEditingController();
  final _password = TextEditingController(text: kDefaultPatientPassword);
  final _pregnancyNumber = TextEditingController(text: '1');

  bool _obscurePassword = true;
  bool _isPregnant = false;

  String? _primaryDoctor;
  DateTime? _dob;
  String? _gender;
  String? _bloodType;
  String? _status;
  DateTime? _lmp;
  DateTime? _edd;
  String? _midwife;
  String? _doctor;
  String? _riskLevel;

  @override
  void dispose() {
    for (final c in [
      _firstName,
      _lastName,
      _phone,
      _email,
      _address1,
      _address2,
      _emergencyFirstName,
      _emergencyLastName,
      _emergencyPhone,
      _password,
      _pregnancyNumber,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime? get _computedEdd {
    final lmp = _lmp;
    return lmp?.add(const Duration(days: 280));
  }

  List<String> _primaryDoctorOptions() {
    final staff = ref.read(staffProvider).valueOrNull ?? const <StaffMember>[];
    final doctors = staff
        .where((s) =>
            s.role.toLowerCase().contains('doctor') ||
            s.role.toLowerCase().contains('physician'))
        .map((s) => s.name)
        .where((n) => n.isNotEmpty)
        .toList();
    if (doctors.isNotEmpty) return doctors;
    final anyStaff = staff.map((s) => s.name).where((n) => n.isNotEmpty).toList();
    return anyStaff.isNotEmpty ? anyStaff : _fallbackDoctors;
  }

  List<String> _midwifeOptions() {
    final staff = ref.read(staffProvider).valueOrNull ?? const <StaffMember>[];
    final midwives = staff
        .where((s) =>
            s.role.toLowerCase().contains('midwife') ||
            s.role.toLowerCase().contains('nurse'))
        .map((s) => s.name)
        .where((n) => n.isNotEmpty)
        .toList();
    if (midwives.isNotEmpty) return midwives;
    return _primaryDoctorOptions();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AdminColors.cardBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AdminColors.cardBorder),
      ),
      child: SizedBox(
        width: 720,
        height: MediaQuery.sizeOf(context).height * 0.84,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildForm()),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 18, 16, 18),
      decoration: const BoxDecoration(
        color: AdminColors.cardBg,
        border: Border(bottom: BorderSide(color: AdminColors.divider)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AdminColors.accentPink,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.person_add,
                size: 20, color: AdminColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Add New Patient',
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

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: const BoxDecoration(
        color: AdminColors.cardBg,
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
            icon: const Icon(Icons.person_add, size: 16),
            label: const Text('Add New Patient'),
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

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPatientInformation(),
            const Divider(color: AdminColors.divider, height: 32),
            _buildAddressInformation(),
            const Divider(color: AdminColors.divider, height: 32),
            _buildEmergencyContact(),
            const Divider(color: AdminColors.divider, height: 32),
            _buildPregnancySwitch(),
            if (_isPregnant) ...[
              const SizedBox(height: 16),
              _buildPregnancySection(),
            ],
          ],
        ),
      ),
    );
  }

  // ── Section 1: Patient Information ─────────────────────────────
  Widget _buildPatientInformation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Patient Information'),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _initialsAvatar(),
            const SizedBox(width: 12),
Expanded(
                child: Text("Profile photo uploads aren't supported yet; the "
                    'avatar shows the initials automatically.',
                    style: GoogleFonts.nunito(
                        fontSize: 11, color: AdminColors.textMuted)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _textField(_firstName, 'First Name', required: true)),
            const SizedBox(width: 14),
            Expanded(child: _textField(_lastName, 'Last Name', required: true)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: _phoneField(_phone, 'Phone Number',
                  required: true, hint: '000-000-000'),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 3,
              child: _textField(_email, 'Email Address',
                  required: true, keyboardType: TextInputType.emailAddress),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _selectField('Primary Doctor', _primaryDoctor,
                _primaryDoctorOptions(), (v) => setState(() => _primaryDoctor = v))),
            const SizedBox(width: 14),
            Expanded(
              child: _dateField('Date of Birth', _dob,
                  (v) => setState(() => _dob = v)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _genderField()),
            const SizedBox(width: 14),
            Expanded(child: _bloodTypeField()),
            const SizedBox(width: 14),
            Expanded(child: _statusField()),
          ],
        ),
        const SizedBox(height: 20),
        _passwordField(),
      ],
    );
  }

  Widget _initialsAvatar() {
    final initials = ((_firstName.text.isNotEmpty ? _firstName.text[0] : '')
                +
            (_lastName.text.isNotEmpty ? _lastName.text[0] : ''))
        .toUpperCase();
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AdminColors.accentPink,
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Center(
        child: initials.isEmpty
            ? const Icon(Icons.person, size: 28, color: AdminColors.textLight)
            : Text(initials,
                style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.primary)),
      ),
    );
  }

  // ── Section 2: Address Information ─────────────────────────────
  Widget _buildAddressInformation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Address Information'),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _textField(_address1, 'Address 1')),
            const SizedBox(width: 14),
            Expanded(
                child: _textField(_address2, 'Address 2 (optional)')),
          ],
        ),
      ],
    );
  }

  // ── Section 3: Emergency contact ───────────────────────────────
  Widget _buildEmergencyContact() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Emergency Contact'),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: _textField(_emergencyFirstName, 'First Name',
                    required: true)),
            const SizedBox(width: 14),
            Expanded(
                child: _textField(_emergencyLastName, 'Last Name',
                    required: true)),
          ],
        ),
        const SizedBox(height: 14),
        _phoneField(_emergencyPhone, 'Phone Number',
            required: true, hint: '000-000-000'),
      ],
    );
  }

  // ── Pregnancy switch + section ─────────────────────────────────
  Widget _buildPregnancySwitch() {
    return Row(
      children: [
        ThemedSwitch(
          value: _isPregnant,
          onChanged: (v) => setState(() => _isPregnant = v),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AdminColors.accentPink,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.pregnant_woman,
              size: 18, color: AdminColors.primary),
        ),
        const SizedBox(width: 10),
        Text('Is the patient currently pregnant?',
            style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AdminColors.textPrimary)),
      ],
    );
  }

  Widget _buildPregnancySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.accentCream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Pregnancy Information'),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _textField(_pregnancyNumber, 'Pregnancy #',
                    required: true, keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _dateField('Last Menstrual Period', _lmp,
                    (v) => setState(() {
                      _lmp = v;
                      _edd = _computedEdd ?? _edd;
                    }),
                    hint: 'Auto: EDD = LMP + 280 days'),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _dateField('Estimated Due Date', _edd ?? _computedEdd,
                    (v) => setState(() => _edd = v)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: _selectField('Assigned Midwife', _midwife,
                      _midwifeOptions(), (v) => setState(() => _midwife = v))),
              const SizedBox(width: 14),
              Expanded(
                  child: _selectField('Assigned Doctor', _doctor,
                      _primaryDoctorOptions(), (v) => setState(() => _doctor = v))),
              const SizedBox(width: 14),
              Expanded(
                  child: _selectField('Risk Level', _riskLevel, _riskOptions,
                      (v) => setState(() => _riskLevel = v))),
            ],
          ),
        ],
      ),
    );
  }

  // ── Shared form pieces ─────────────────────────────────────────
  Widget _sectionTitle(String text) {
    return Text(text,
        style: GoogleFonts.fredoka(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AdminColors.primary));
  }

  Widget _fieldLabel(String label, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          if (required) ...[
            const SizedBox(width: 2),
            Text('*',
                style: GoogleFonts.nunito(
                    fontSize: 12, color: AdminColors.error)),
          ],
        ],
      ),
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label, required: required),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: required
              ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
              : null,
          onChanged: (_) => setState(() {}),
          decoration: _inputDecoration(),
        ),
      ],
    );
  }

  Widget _phoneField(
    TextEditingController controller,
    String label, {
    required bool required,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label, required: required),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(
                      right: BorderSide(color: AdminColors.border)),
                ),
                child: Text('+63',
                    style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.textSecondary)),
              ),
              Expanded(
                child: TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  validator: required
                      ? (v) => (v == null || v.trim().isEmpty)
                          ? 'Required'
                          : null
                      : null,
                  decoration: _inputDecoration(borderless: true)
                      .copyWith(hintText: hint),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _passwordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Login Password'),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Min 6 characters' : null,
                  decoration: _inputDecoration(borderless: true),
                ),
              ),
              IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  size: 18,
                  color: AdminColors.textMuted,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text('Default: MommaLife2026! — change after the patient\'s first sign in.',
            style: GoogleFonts.nunito(
                fontSize: 11, color: AdminColors.textMuted)),
      ],
    );
  }

  Widget _selectField(
    String label,
    String? value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        const SizedBox(height: 10),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              hint: Text('Select',
                  style: GoogleFonts.nunito(
                      fontSize: 13, color: AdminColors.textLight)),
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AdminColors.textPrimary),
              icon: const Icon(Icons.expand_more,
                  size: 18, color: AdminColors.textMuted),
              items: options
                  .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _dateField(
    String label,
    DateTime? value,
    ValueChanged<DateTime?> onChanged, {
    String? hint,
  }) {
    final formatted =
        value == null ? null : DateFormat('dd MMM yyyy').format(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        const SizedBox(height: 10),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value ?? DateTime.now(),
              firstDate: DateTime(1930),
              lastDate: DateTime.now().add(const Duration(days: 400)),
            );
            if (picked != null) onChanged(picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AdminColors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today,
                    size: 14, color: AdminColors.textMuted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    formatted ?? hint ?? 'Select date',
                    style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: formatted == null
                            ? AdminColors.textLight
                            : AdminColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _genderField() {
    return _selectField('Gender', _gender, _genderOptions,
        (v) => setState(() => _gender = v));
  }

  Widget _bloodTypeField() {
    return _selectField('Blood Type', _bloodType, _bloodTypeOptions,
        (v) => setState(() => _bloodType = v));
  }

  Widget _statusField() {
    return _selectField('Status', _status, _statusOptions,
        (v) => setState(() => _status = v));
  }

  InputDecoration _inputDecoration({bool borderless = false}) {
    if (borderless) {
      return const InputDecoration(
        isDense: true,
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      );
    }
    return InputDecoration(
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
        borderSide: const BorderSide(color: AdminColors.primary, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AdminColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AdminColors.error, width: 1.4),
      ),
    );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      _messenger('Please fill in the required fields.');
      return;
    }
    if (_isPregnant && _lmp == null && _edd == null) {
      _messenger('Add a date for the last menstrual period or the due date.');
      return;
    }

    final address = [
      _address1.text.trim(),
      _address2.text.trim(),
    ].where((a) => a.isNotEmpty).join(', ');

    final id = 'p_${DateTime.now().millisecondsSinceEpoch}';
    final name = '${_firstName.text.trim()} ${_lastName.text.trim()}';

    final pregnancyId = _isPregnant ? id : null;
    final edd = _isPregnant ? (_edd ?? _computedEdd) : null;

    final patient = Patient(
      id: id,
      name: name,
      email: _email.text.trim().toLowerCase(),
      phone: '+63 ${_phone.text.trim()}',
      address: address,
      dob: _dob == null ? '' : DateFormat('dd MMM yyyy').format(_dob!),
      gender: _gender ?? '',
      bloodType: _bloodType ?? '',
      emergencyContact: _emergencyFirstName.text.trim().isEmpty
          ? ''
          : '${_emergencyFirstName.text.trim()} '
              '${_emergencyLastName.text.trim()} (+63 ${_emergencyPhone.text.trim()})',
      currentPregnancyId: pregnancyId,
      edd: edd,
      riskLevel: _isPregnant
          ? (_riskLevel?.toLowerCase() ?? 'low')
          : null,
    );

    Pregnancy? pregnancy;
    if (_isPregnant) {
      pregnancy = Pregnancy(
        id: id,
        patientId: id,
        number: int.tryParse(_pregnancyNumber.text.trim()) ?? 1,
        startDate: _lmp,
        edd: edd,
        assignedMidwifeId: _midwife,
        assignedDoctorId: _doctor,
        riskLevel: _riskLevel?.toLowerCase() ?? 'low',
        isCurrent: true,
      );
    }

    Navigator.of(context).pop(NewPatientData(
      patient: patient,
      pregnancy: pregnancy,
      password: _password.text.trim().isEmpty
          ? kDefaultPatientPassword
          : _password.text.trim(),
    ));
  }

  void _messenger(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
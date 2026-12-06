import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/core/theme/app_text_styles.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/domain/entities/clinic_service.dart';
import 'package:mommolife/domain/entities/maternity_package.dart';

class BookAppointmentScreen extends ConsumerStatefulWidget {
  const BookAppointmentScreen({
    super.key,
    this.initialDate,
    this.editAppointment,
  });

  final DateTime? initialDate;
  final Appointment? editAppointment;

  @override
  ConsumerState<BookAppointmentScreen> createState() =>
      _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends ConsumerState<BookAppointmentScreen> {
  late DateTime _date;
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  final Set<String> _selectedServices = {};
  final Set<String> _selectedPackages = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.editAppointment;
    if (existing != null) {
      _date = existing.startAt;
      _time = TimeOfDay.fromDateTime(existing.startAt);
      _selectedServices.addAll(existing.services);
    } else {
      _date = widget.initialDate ?? DateTime.now();
    }
  }

  @override
  Widget build(BuildContext context) {
    final servicesAsync = ref.watch(servicesProvider);
    final packagesAsync = ref.watch(packagesProvider);

    final services = servicesAsync.valueOrNull ?? const <ClinicService>[];
    final packages = packagesAsync.valueOrNull ?? const <MaternityPackage>[];

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.warmBrown,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close, color: Colors.white),
        ),
        title: Text(
          widget.editAppointment != null
              ? 'Reschedule Appointment'
              : 'Book Appointment',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Services',
              style:
                  AppTextStyles.body(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Select one or more services',
              style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          _buildServiceChips(services),
          const SizedBox(height: 20),
          Text('Packages',
              style:
                  AppTextStyles.body(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Select one or more packages',
              style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          _buildPackageChips(packages, services),
          const SizedBox(height: 20),
          Text('Date',
              style:
                  AppTextStyles.body(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildDateSelector(),
          const SizedBox(height: 20),
          Text('Time',
              style:
                  AppTextStyles.body(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildTimeSelector(),
          const SizedBox(height: 12),
          _buildInPersonNotice(),
          if (_hasSelection) ...[
            const SizedBox(height: 20),
            _buildSummary(services, packages),
          ],
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: (_saving || !_hasSelection) ? null : _save,
            icon: const Icon(Icons.check, size: 18),
            label: Text(
              _saving ? 'Saving...' : 'Save Appointment',
              style:
                  GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50)),
              elevation: 4,
            ),
          ),
        ],
      ),
    );
  }

  bool get _hasSelection =>
      _selectedServices.isNotEmpty || _selectedPackages.isNotEmpty;

  Widget _buildServiceChips(List<ClinicService> services) {
    if (services.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Text('No services available',
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted)),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: services.map((s) {
        final selected = _selectedServices.contains(s.name);
        return GestureDetector(
          onTap: () => setState(() {
            if (selected) {
              _selectedServices.remove(s.name);
            } else {
              _selectedServices.add(s.name);
            }
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.coral : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? AppColors.coral : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.check, size: 14, color: Colors.white),
                  ),
                Flexible(
                  child: Text(
                    s.name,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: selected ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (s.price > 0) ...[
                  const SizedBox(width: 4),
                  Text(
                    '₱${s.price.toStringAsFixed(0)}',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white70 : AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPackageChips(
      List<MaternityPackage> packages, List<ClinicService> allServices) {
    if (packages.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Text('No packages available',
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted)),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: packages.map((p) {
        final selected = _selectedPackages.contains(p.name);
        final includedServices = allServices
            .where((s) => p.serviceIds.contains(s.id))
            .toList();
        return GestureDetector(
          onTap: () => setState(() {
            if (selected) {
              _selectedPackages.remove(p.name);
            } else {
              _selectedPackages.add(p.name);
            }
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.coral : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? AppColors.coral : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.check, size: 14, color: Colors.white),
                  ),
                Flexible(
                  child: Text(
                    p.name,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: selected ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (p.price > 0) ...[
                  const SizedBox(width: 4),
                  Text(
                    '₱${p.price.toStringAsFixed(0)}',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white70 : AppColors.textMuted,
                    ),
                  ),
                ],
                if (includedServices.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => _showPackageDetails(p, includedServices),
                    child: Icon(
                      Icons.info_outline,
                      size: 14,
                      color: selected ? Colors.white70 : AppColors.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  void _showPackageDetails(MaternityPackage pkg, List<ClinicService> services) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.8,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                pkg.name,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (pkg.description != null && pkg.description!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  pkg.description!,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 8),
            if (pkg.price > 0)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.blush.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Package Price: ₱${pkg.price.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'Included Services (${services.length})',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: services.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final service = services[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.dustyRose.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text(
                      service.name,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: service.description != null
                        ? Text(
                            service.description!,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          )
                        : null,
                    trailing: service.price > 0
                        ? Text(
                            '₱${service.price.toStringAsFixed(0)}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          )
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(List<ClinicService> services, List<MaternityPackage> packages) {
    final selectedServiceItems =
        services.where((s) => _selectedServices.contains(s.name)).toList();
    final selectedPackageItems =
        packages.where((p) => _selectedPackages.contains(p.name)).toList();

    num totalPrice = 0;
    for (final s in selectedServiceItems) {
      totalPrice += s.price;
    }
    for (final p in selectedPackageItems) {
      totalPrice += p.price;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blush.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.dustyRose.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Booking Summary',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (selectedServiceItems.isNotEmpty) ...[
            Text(
              'Services',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            for (final s in selectedServiceItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        s.name,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      s.price > 0 ? '₱${s.price.toStringAsFixed(0)}' : 'Free',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
          ],
          if (selectedPackageItems.isNotEmpty) ...[
            Text(
              'Packages',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            for (final p in selectedPackageItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        p.name,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      p.price > 0 ? '₱${p.price.toStringAsFixed(0)}' : 'Free',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
          ],
          const Divider(height: 1, color: AppColors.dustyRose),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                totalPrice > 0 ? '₱${totalPrice.toStringAsFixed(0)}' : 'Free',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    return OutlinedButton.icon(
      onPressed: _pickDate,
      icon: const Icon(Icons.calendar_today,
          size: 16, color: AppColors.primary),
      label: Text(
        DateFormat('MMMM d, yyyy').format(_date),
        style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        alignment: Alignment.centerLeft,
        side: const BorderSide(color: AppColors.dustyRose),
        backgroundColor: Colors.white,
      ),
    );
  }

  Widget _buildTimeSelector() {
    return OutlinedButton.icon(
      onPressed: _pickTime,
      icon: const Icon(Icons.access_time,
          size: 16, color: AppColors.primary),
      label: Text(
        _time.format(context),
        style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        alignment: Alignment.centerLeft,
        side: const BorderSide(color: AppColors.dustyRose),
        backgroundColor: Colors.white,
      ),
    );
  }

  Widget _buildInPersonNotice() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.dustyRose),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined,
              size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'This appointment will be held in-person at the clinic.',
              style: GoogleFonts.inter(
                  fontSize: 12, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (!_hasSelection) {
      _toast('Please select at least one service or package');
      return;
    }
    setState(() => _saving = true);

    final allSelected = [..._selectedServices, ..._selectedPackages];
    final serviceString = allSelected.join(', ');

    final startAt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    final isEdit = widget.editAppointment != null;
    final appointment = isEdit
        ? widget.editAppointment!.copyWith(
            startAt: startAt,
            service: serviceString,
            services: allSelected,
          )
        : Appointment(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            patientId: ref.read(mobilePatientIdProvider),
            startAt: startAt,
            service: serviceString,
            services: allSelected,
            mode: 'In-Person',
            status: 'Schedule',
            walkIn: false,
          );

    await ref
        .read(appointmentsRepositoryProvider)
        .createAppointment(appointment);

    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context, appointment);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

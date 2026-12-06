import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/clinic_service.dart';
import 'package:mommolife/domain/entities/maternity_package.dart';
import 'package:mommolife/web/widgets/ui/mommo_modal.dart';
import 'package:mommolife/web/widgets/ui/admin_card.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';

class PackagesScreen extends ConsumerStatefulWidget {
  const PackagesScreen({super.key});

  @override
  ConsumerState<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends ConsumerState<PackagesScreen> {
  String _statusFilter = 'active';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final packagesAsync = ref.watch(packagesProvider);
    final servicesAsync = ref.watch(servicesProvider);
    final services = servicesAsync.valueOrNull ?? const <ClinicService>[];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: packagesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text(
            'Could not load packages.\n$err',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(color: AdminColors.textSecondary),
          ),
        ),
        data: (packages) {
          final filtered = packages.where((p) {
            final isActive = p.active;
            final matchesStatus = _statusFilter == 'All' ||
                (isActive && _statusFilter == 'active') ||
                (!isActive && _statusFilter == 'archived');
            final matchesSearch = _searchQuery.isEmpty ||
                p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                (p.description ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
            return matchesStatus && matchesSearch;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Packages',
                      style: GoogleFonts.fredoka(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: AdminColors.textPrimary)),
                  ElevatedButton.icon(
                    onPressed: () => _showPackageSheet(context, ref, null, services, isAdd: true),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Package'),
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
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildFilterTab('All', 'All'),
                  const SizedBox(width: 4),
                  _buildFilterTab('Active', 'active'),
                  const SizedBox(width: 4),
                  _buildFilterTab('Archived', 'archived'),
                  const Spacer(),
                  Container(
                    width: 240,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AdminColors.cardBorder),
                    ),
                    child: TextField(
                      style: GoogleFonts.nunito(fontSize: 12),
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'Search packages...',
                        hintStyle: GoogleFonts.nunito(color: AdminColors.textMuted, fontSize: 12),
                        prefixIcon: const Icon(Icons.search, size: 16, color: AdminColors.textMuted),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: filtered.isEmpty
                    ? _buildEmptyState()
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final crossAxisCount = constraints.maxWidth > 900
                              ? 3
                              : constraints.maxWidth > 600
                                  ? 2
                                  : 1;
                          return GridView.count(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.82,
                            children: filtered
                                .map((p) => _buildPackageCard(context, ref, p, services))
                                .toList(),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterTab(String label, String value) {
    final isActive = _statusFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _statusFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AdminColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isActive ? AdminColors.primary : AdminColors.cardBorder),
          boxShadow: isActive
              ? [BoxShadow(color: AdminColors.primary.withValues(alpha: 0.2), blurRadius: 4)]
              : null,
        ),
        child: Text(label,
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : AdminColors.textMuted)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inventory_2_outlined, size: 48, color: AdminColors.textLight),
          const SizedBox(height: 12),
          Text('No packages found', style: GoogleFonts.nunito(fontSize: 14, color: AdminColors.textMuted)),
        ],
      ),
    );
  }

  Widget _buildPackageCard(
      BuildContext context, WidgetRef ref, MaternityPackage package, List<ClinicService> services) {
    final isActive = package.active;
    final includedServices = services.where((s) => package.serviceIds.contains(s.id)).toList();

    return AdminCard(
      radius: 14,
      padding: EdgeInsets.zero,
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.inventory_2, size: 18, color: Color(0xFF9333EA)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(package.name,
                              style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w700, color: AdminColors.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          if (package.description != null && package.description!.isNotEmpty)
                            Text(package.description!,
                                style: GoogleFonts.nunito(fontSize: 11, color: AdminColors.textMuted),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Badge(
                      label: isActive ? 'Active' : 'Archived',
                      backgroundColor: isActive ? AdminColors.successBg : AdminColors.pageBg,
                      foregroundColor: isActive ? AdminColors.success : AdminColors.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('₱${package.price.toStringAsFixed(0)}',
                        style: GoogleFonts.fredoka(fontSize: 22, fontWeight: FontWeight.w700, color: AdminColors.primary)),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text('TOTAL', style: GoogleFonts.nunito(fontSize: 10, color: AdminColors.textMuted)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Services list
          if (includedServices.isNotEmpty) ...[
            const Divider(height: 1, color: AdminColors.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('INCLUDED SERVICES (${includedServices.length})',
                      style: GoogleFonts.nunito(
                          fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
                  const SizedBox(height: 8),
                  ...includedServices.take(3).map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, size: 12, color: AdminColors.success),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(s.name,
                                  style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textSecondary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ),
                            Text('₱${s.price.toStringAsFixed(0)}',
                                style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
                          ],
                        ),
                      )),
                  if (includedServices.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text('+${includedServices.length - 3} more',
                          style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w600, color: AdminColors.primary)),
                    ),
                ],
              ),
            ),
          ],

          const Spacer(),

          // Actions
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AdminColors.divider, width: 1)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _buildCardAction(Icons.visibility_outlined, 'View', () =>
                    _showPackageSheet(context, ref, package, services, isView: true, isAdd: false)),
                const SizedBox(width: 6),
                _buildCardAction(Icons.edit_outlined, 'Edit', () =>
                    _showPackageSheet(context, ref, package, services, isView: false, isAdd: false)),
                const SizedBox(width: 6),
                _buildCardAction(
                  isActive ? Icons.archive_outlined : Icons.restore,
                  isActive ? 'Archive' : 'Restore',
                  () => _togglePackageStatus(context, ref, package),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardAction(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: AdminColors.pageBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: AdminColors.textMuted),
              const SizedBox(width: 4),
              Text(label,
                  style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }

  void _showPackageSheet(
      BuildContext context, WidgetRef ref, MaternityPackage? package, List<ClinicService> services,
      {required bool isAdd, bool isView = false}) {
    final packageEligibleServices = services
        .where((s) => s.visibility == 'package-only' || s.visibility == 'both')
        .toList();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PackageSheet(
        package: package,
        allServices: packageEligibleServices,
        isView: isView,
        isAdd: isAdd,
        onSave: (savedPackage) async {
          final repo = ref.read(packagesRepositoryProvider);
          await repo.savePackage(savedPackage);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _togglePackageStatus(BuildContext context, WidgetRef ref, MaternityPackage package) async {
    final isRestore = !package.active;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(isRestore ? 'Restore Package?' : 'Archive Package?',
            style: GoogleFonts.fredoka(fontSize: 18, color: AdminColors.textPrimary)),
        content: Text(
          isRestore
              ? 'Restore "${package.name}" back to active status?'
              : 'Archive "${package.name}"? It will be moved to the archive.',
          style: GoogleFonts.nunito(fontSize: 14, color: AdminColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(isRestore ? 'Restore' : 'Archive',
                style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isRestore ? AdminColors.success : const Color(0xFFD97706))),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      final repo = ref.read(packagesRepositoryProvider);
      await repo.savePackage(package.copyWith(active: isRestore));
    }
  }

}

extension MaternityPackageCopyWith on MaternityPackage {
  MaternityPackage copyWith({
    String? id,
    String? name,
    String? description,
    num? price,
    List<String>? serviceIds,
    bool? active,
  }) {
    return MaternityPackage(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      serviceIds: serviceIds ?? this.serviceIds,
      active: active ?? this.active,
    );
  }
}

// ── Package Sheet ──────────────────────────────────────────
class _PackageSheet extends StatefulWidget {
  final MaternityPackage? package;
  final List<ClinicService> allServices;
  final bool isView;
  final bool isAdd;
  final ValueChanged<MaternityPackage> onSave;

  const _PackageSheet({
    this.package,
    required this.allServices,
    required this.isView,
    this.isAdd = false,
    required this.onSave,
  });

  @override
  State<_PackageSheet> createState() => _PackageSheetState();
}

class _PackageSheetState extends State<_PackageSheet> {
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _descController;
  late List<String> _selectedServiceIds;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.package?.name ?? '');
    _priceController = TextEditingController(text: widget.package?.price.toString() ?? '0');
    _descController = TextEditingController(text: widget.package?.description ?? '');
    _selectedServiceIds = List.from(widget.package?.serviceIds ?? const []);
    _active = widget.package?.active ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = widget.isView;
    final title = widget.isAdd ? 'Add Package' : widget.isView ? 'Package Details' : 'Edit Package';

    return MommoModal(
      title: title,
      readOnly: readOnly,
      actions: readOnly
          ? null
          : [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: AdminColors.cardBorder),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text('Cancel',
                      style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: AdminColors.textMuted)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    if (_nameController.text.isEmpty) return;
                    final packageId = widget.package?.id.isNotEmpty == true
                        ? widget.package!.id
                        : 'pkg-${DateTime.now().millisecondsSinceEpoch}';
                    widget.onSave(MaternityPackage(
                      id: packageId,
                      name: _nameController.text.trim(),
                      description: _descController.text.trim(),
                      price: num.tryParse(_priceController.text.trim()) ?? 0,
                      serviceIds: _selectedServiceIds,
                      active: _active,
                    ));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(widget.isAdd ? 'Add Package' : 'Save Changes',
                      style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
      child: readOnly ? _buildViewMode() : _buildEditMode(),
    );
  }

  Widget _buildViewMode() {
    final includedServices = widget.allServices.where((s) => _selectedServiceIds.contains(s.id)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: const Color(0xFFF3E8FF), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.inventory_2, color: Color(0xFF9333EA)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_nameController.text,
                      style: GoogleFonts.nunito(
                          fontSize: 16, fontWeight: FontWeight.w700, color: AdminColors.textPrimary)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AdminColors.pageBg, borderRadius: BorderRadius.circular(12)),
          child: Text('PACKAGE PRICE: ₱${_priceController.text}',
              style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w700, color: AdminColors.textPrimary)),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AdminColors.pageBg, borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('INCLUDED SERVICES',
                  style: GoogleFonts.nunito(
                      fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
              const SizedBox(height: 8),
              if (includedServices.isEmpty)
                Text('No linked services selected.',
                    style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted))
              else
                ...includedServices.map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.check, size: 10, color: AdminColors.success),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(s.name,
                                  style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textSecondary))),
                          Text('₱${s.price}',
                              style: GoogleFonts.nunito(
                                  fontSize: 12, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
                        ],
                      ),
                    )),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AdminColors.pageBg, borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DESCRIPTION',
                  style: GoogleFonts.nunito(
                      fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
              const SizedBox(height: 4),
              Text(_descController.text,
                  style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField('Package Name', _nameController, 'e.g. Maternal Care Package'),
        const SizedBox(height: 16),
        _buildField('Price (PHP)', _priceController, '0', isNumber: true),
        const SizedBox(height: 16),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            title: Text('Active',
                style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
            activeThumbColor: AdminColors.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text('SELECT INCLUDED SERVICES',
            style: GoogleFonts.nunito(
                fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
        const SizedBox(height: 8),
        if (widget.allServices.isEmpty)
          Text('No bookable services available.',
              style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted))
        else
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AdminColors.border),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: widget.allServices.map((s) {
                final isSelected = _selectedServiceIds.contains(s.id);
                return CheckboxListTile(
                  title: Text(s.name,
                      style: GoogleFonts.nunito(
                          fontSize: 13, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
                  subtitle: Text('₱${s.price}',
                      style: GoogleFonts.nunito(fontSize: 11, color: AdminColors.textMuted)),
                  value: isSelected,
                  fillColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AdminColors.primary;
                    }
                    return Colors.transparent;
                  }),
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        _selectedServiceIds.add(s.id);
                      } else {
                        _selectedServiceIds.remove(s.id);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
        const SizedBox(height: 16),
        _buildField('Description', _descController, 'Detailed description...', maxLines: 3),
      ],
    );
  }

  Widget _buildField(String label, TextEditingController controller, String hint,
      {bool isNumber = false, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : null,
          maxLines: maxLines,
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
}
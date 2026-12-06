import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/clinic_service.dart';
import 'package:mommolife/web/widgets/mommo_data_table.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';
import 'package:mommolife/web/widgets/ui/mommo_modal.dart';

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key});

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  String _statusFilter = 'active';

  @override
  Widget build(BuildContext context) {
    final servicesAsync = ref.watch(servicesProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: servicesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text(
            'Could not load services.\n$err',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(color: AdminColors.textSecondary),
          ),
        ),
        data: (services) {
          final filteredServices = services.where((s) {
            final matchesStatus = _statusFilter == 'All' || (s.active && _statusFilter == 'active') || (!s.active && _statusFilter == 'archived');
            return matchesStatus;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Services',
                      style: GoogleFonts.fredoka(fontSize: 24, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
                  ElevatedButton.icon(
                    onPressed: () => _showServiceSheet(context, ref, null, isAdd: true),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Service'),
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
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: MommoDataTable(
                  showSearch: true,
                  searchHint: 'Search services...',
                  columns: [
                    const MommoTableColumn(
                      label: 'Service Name', sortKey: 'name', flex: 3, sortable: true,
                      cellBuilder: _buildNameCell,
                    ),
                    MommoTableColumn(
                      label: 'Category', sortKey: 'category', flex: 2, sortable: true,
                      cellBuilder: (row, value) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AdminColors.pageBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(value.toString(), style: GoogleFonts.nunito(fontSize: 11, color: AdminColors.textMuted)),
                      ),
                    ),
                    MommoTableColumn(
                      label: 'Visibility', sortKey: 'visibility', flex: 1, sortable: true,
                      cellBuilder: (row, value) => _buildVisibilityBadge(value.toString()),
                    ),
                    MommoTableColumn(
                      label: 'PhilHealth', sortKey: 'philhealthPrice', flex: 1, sortable: true,
                      cellBuilder: (row, value) {
                        if (value == null) {
                          return Text(
                            'No coverage',
                            style: GoogleFonts.nunito(
                                fontSize: 11, color: AdminColors.textMuted),
                          );
                        }
                        final amount = value is num
                            ? value
                            : num.tryParse(value.toString()) ?? 0;
                        return Text(
                          '₱${amount.toStringAsFixed(0)}',
                          style: GoogleFonts.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AdminColors.textPrimary),
                        );
                      },
                    ),
                    MommoTableColumn(
                      label: 'Non-PhilHealth', sortKey: 'price', flex: 1, sortable: true,
                      cellBuilder: (row, value) => Text(
                        '₱${(value is num ? value : num.tryParse(value.toString()) ?? 0).toStringAsFixed(0)}',
                        style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w700, color: AdminColors.textPrimary),
                      ),
                    ),
                    MommoTableColumn(
                      label: 'Status', sortKey: 'status', flex: 1,
                      cellBuilder: (row, value) => _buildStatusBadge(value.toString()),
                    ),
                    const MommoTableColumn(
                      label: 'Actions', sortKey: 'actions', width: 100,
                    ),
                  ],
                  rows: filteredServices.map((s) => {
                    'id': s.id,
                    'name': s.name,
                    'category': s.category ?? '',
                    'visibility': s.visibility,
                    'price': s.price,
                    'philhealthPrice': s.philhealthPrice,
                    'description': s.description ?? '',
                    'status': s.active ? 'active' : 'archived',
                  }).toList(),
                  onRowTap: (row) => _showServiceSheet(context, ref, ClinicService(
                    id: row['id'].toString(),
                    name: row['name'].toString(),
                    category: row['category'].toString(),
                    visibility: row['visibility'].toString(),
                    price: row['price'] as num,
                    philhealthPrice: row['philhealthPrice'] as num?,
                    description: row['description'].toString(),
                    active: row['status'] == 'active',
                  ), isView: true, isAdd: false),
                  rowActions: (row) => [
                    const PopupMenuItem(
                      value: 'view',
                      child: Row(children: [
                        Icon(Icons.visibility, size: 16),
                        SizedBox(width: 8),
                        Text('View'),
                      ]),
                    ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(children: [
                        Icon(Icons.edit, size: 16),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ]),
                    ),
                    PopupMenuItem(
                      value: 'archive',
                      child: Row(children: [
                        Icon(row['status'] == 'archived' ? Icons.restore : Icons.archive, size: 16),
                        const SizedBox(width: 8),
                        Text(row['status'] == 'archived' ? 'Restore' : 'Archive'),
                      ]),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                        const SizedBox(width: 8),
                        Text('Delete', style: TextStyle(color: Colors.red)),
                      ]),
                    ),
                  ],
                  onRowAction: (row, action) {
                    final service = ClinicService(
                      id: row['id'].toString(),
                      name: row['name'].toString(),
                      category: row['category'].toString(),
                      visibility: row['visibility'].toString(),
                      price: row['price'] as num,
                      description: row['description'].toString(),
                      active: row['status'] == 'active',
                    );
                    switch (action) {
                      case 'view':
                        _showServiceSheet(context, ref, service, isView: true, isAdd: false);
                        break;
                      case 'edit':
                        _showServiceSheet(context, ref, service, isView: false, isAdd: false);
                        break;
                      case 'archive':
                        _toggleServiceStatus(context, ref, service);
                        break;
                      case 'delete':
                        _deleteService(context, ref, service.id);
                        break;
                    }
                  },
                  emptyStateMessage: 'No services found',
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
                fontSize: 12, fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : AdminColors.textMuted)),
      ),
    );
  }

  static Widget _buildNameCell(Map<String, dynamic> row, dynamic value) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AdminColors.accentPink,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.medical_services, size: 16, color: AdminColors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(value.toString(),
              style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: AdminColors.textPrimary),
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    final isActive = status == 'active';
    return Badge(
      label: isActive ? 'Active' : 'Archived',
      backgroundColor: isActive ? AdminColors.successBg : AdminColors.pageBg,
      foregroundColor: isActive ? AdminColors.success : AdminColors.textMuted,
    );
  }

  static Widget _buildVisibilityBadge(String visibility) {
    final (label, bg, fg) = switch (visibility) {
      'package-only' => ('Package Only', const Color(0xFFFEF3C7), const Color(0xFFB45309)),
      'both' => ('Both', const Color(0xFFDBEAFE), const Color(0xFF1D4ED8)),
      _ => ('Standalone', const Color(0xFFD1FAE5), const Color(0xFF047857)),
    };
    return Badge(
      label: label,
      backgroundColor: bg,
      foregroundColor: fg,
    );
  }

  void _showServiceSheet(BuildContext context, WidgetRef ref, ClinicService? service, {required bool isAdd, bool isView = false}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ServiceSheet(
        service: service,
        isView: isView,
        isAdd: isAdd,
        onSave: (data) async {
          final repository = ref.read(servicesRepositoryProvider);
          final newService = ClinicService(
            id: data['id'] ?? '',
            name: data['name'],
            description: data['description'],
            price: data['price'],
            philhealthPrice: data['philhealthPrice'],
            category: data['category'],
            visibility: data['visibility'] ?? 'standalone',
            active: data['active'] ?? true,
          );
          await repository.saveService(newService);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _toggleServiceStatus(BuildContext context, WidgetRef ref, ClinicService service) async {
    final isRestore = !service.active;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(isRestore ? 'Restore Service?' : 'Archive Service?',
            style: GoogleFonts.fredoka(fontSize: 18, color: AdminColors.textPrimary)),
        content: Text(
          isRestore
              ? 'Restore "${service.name}" back to active status?'
              : 'Archive "${service.name}"? It will be moved to the archive.',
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
                style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600,
                    color: isRestore ? AdminColors.success : const Color(0xFFD97706))),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      final repository = ref.read(servicesRepositoryProvider);
      await repository.saveService(service.copyWith(active: isRestore));
    }
  }

  Future<void> _deleteService(BuildContext context, WidgetRef ref, String serviceId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('Delete Service',
            style: GoogleFonts.fredoka(fontSize: 18, color: AdminColors.textPrimary)),
        content: Text(
          'Are you sure you want to permanently delete this service?',
          style: GoogleFonts.nunito(fontSize: 14, color: AdminColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete',
                style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: AdminColors.error)),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      final repository = ref.read(servicesRepositoryProvider);
      await repository.deleteService(serviceId);
    }
  }
}

extension ClinicServiceCopyWith on ClinicService {
  ClinicService copyWith({
    String? id,
    String? name,
    String? description,
    num? price,
    num? philhealthPrice,
    String? category,
    String? visibility,
    bool? active,
  }) {
    return ClinicService(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      philhealthPrice: philhealthPrice ?? this.philhealthPrice,
      category: category ?? this.category,
      visibility: visibility ?? this.visibility,
      active: active ?? this.active,
    );
  }
}

// ── Service Sheet ──────────────────────────────────────────
class _ServiceSheet extends ConsumerStatefulWidget {
  final ClinicService? service;
  final bool isView;
  final bool isAdd;
  final ValueChanged<Map<String, dynamic>> onSave;

  const _ServiceSheet({this.service, required this.isView, this.isAdd = false, required this.onSave});

  @override
  ConsumerState<_ServiceSheet> createState() => _ServiceSheetState();
}

class _ServiceSheetState extends ConsumerState<_ServiceSheet> {
  late TextEditingController _nameController;
  late TextEditingController _categoryController;
  late TextEditingController _priceController;
  late TextEditingController _philhealthController;
  late TextEditingController _descController;
  bool _active = true;
  String _visibility = 'standalone';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.service?.name ?? '');
    _categoryController = TextEditingController(text: widget.service?.category ?? '');
    _priceController = TextEditingController(text: widget.service?.price.toString() ?? '');
    _philhealthController = TextEditingController(
        text: widget.service?.philhealthPrice?.toString() ?? '');
    _descController = TextEditingController(text: widget.service?.description ?? '');
    _active = widget.service?.active ?? true;
    _visibility = widget.service?.visibility ?? 'standalone';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _philhealthController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = widget.isView;
    final title = widget.isAdd ? 'Add Service' : widget.isView ? 'Service Details' : 'Edit Service';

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
                    widget.onSave({
                      'id': widget.service?.id ?? '',
                      'name': _nameController.text,
                      'category': _categoryController.text,
                      'price': num.tryParse(_priceController.text) ?? 0,
                      'philhealthPrice': num.tryParse(_philhealthController.text),
                      'description': _descController.text,
                      'visibility': _visibility,
                      'active': _active,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(widget.isAdd ? 'Add Service' : 'Save Changes',
                      style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
      child: readOnly ? _buildViewMode() : _buildEditMode(),
    );
  }

  Widget _buildViewMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: AdminColors.accentPink, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.medical_services, color: AdminColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_nameController.text, style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700, color: AdminColors.textPrimary)),
                  Text(_categoryController.text, style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                'PhilHealth Price',
                _philhealthController.text.trim().isEmpty
                    ? 'No coverage'
                    : '₱${_philhealthController.text}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInfoCard(
                'Non-PhilHealth Price',
                '₱${_priceController.text}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
                child: _buildInfoCard(
                    'Status', _active ? 'Active' : 'Archived')),
            const SizedBox(width: 12),
            Expanded(
                child:
                    _buildInfoCard('Category', _categoryController.text)),
          ],
        ),
        const SizedBox(height: 12),
        _buildInfoCard('Visibility',
            _visibility == 'package-only' ? 'Package Only' : _visibility == 'both' ? 'Both' : 'Standalone'),
        const SizedBox(height: 12),
        _buildInfoCard('Description', _descController.text),
      ],
    );
  }

  Widget _buildInfoCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AdminColors.pageBg, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(value, style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildEditMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField('Service Name', _nameController, 'e.g. Prenatal Checkup'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildField('Category', _categoryController, 'e.g. Prenatal')),
            const SizedBox(width: 12),
            Expanded(
                child: _buildField('Non-PhilHealth Price (PHP)',
                    _priceController, '0',
                    isNumber: true)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                child: _buildField('PhilHealth Price (PHP)',
                    _philhealthController, 'Blank = no coverage',
                    isNumber: true)),
            const SizedBox(width: 12),
            const Expanded(child: SizedBox()),
          ],
        ),
        const SizedBox(height: 16),
        Text('Visibility', style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AdminColors.pageBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _visibility,
              isExpanded: true,
              style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textPrimary),
              items: const [
                DropdownMenuItem(value: 'standalone', child: Text('Standalone — shown individually in POS')),
                DropdownMenuItem(value: 'package-only', child: Text('Package Only — hidden from POS')),
                DropdownMenuItem(value: 'both', child: Text('Both — shown individually and in packages')),
              ],
              onChanged: (v) => setState(() => _visibility = v ?? 'standalone'),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            title: Text('Active', style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: AdminColors.textPrimary)),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
            activeThumbColor: AdminColors.primary,
          ),
        ),
        const SizedBox(height: 16),
        _buildField('Description', _descController, 'Brief description...', maxLines: 3),
      ],
    );
  }

  Widget _buildField(String label, TextEditingController controller, String hint,
      {bool isNumber = false, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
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
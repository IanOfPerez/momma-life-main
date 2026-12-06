import 'dart:convert';

import 'package:flutter/material.dart' hide Badge;
import 'package:mommolife/core/utils/download_helper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/core/utils/export_utils.dart';
import 'package:mommolife/core/utils/formatters.dart';
import 'package:mommolife/domain/entities/clinic_transaction.dart';
import 'package:mommolife/web/widgets/mommo_data_table.dart';
import 'package:mommolife/web/widgets/ui/admin_card.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _datetimeFormat = DateFormat('dd MMM yyyy - hh:mm a');

  DateTime? _from;
  DateTime? _to;
  String? _patientFilter;
  String? _methodFilter;
  String? _statusFilter;
  bool _exporting = false;

  void _pickFrom() async {
    final picked = await _showDatePicker(_from, first: true);
    if (picked == null) return;
    setState(() => _from = picked);
  }

  void _pickTo() async {
    final picked = await _showDatePicker(_to, first: false);
    if (picked == null) return;
    setState(() => _to = picked);
  }

  Future<DateTime?> _showDatePicker(DateTime? initial,
      {required bool first}) {
    return showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: initial ?? DateTime.now(),
      helpText: first ? 'Reports from date' : 'Reports to date',
    );
  }

  void _runReport() => setState(() {});

  void _clearFilters() {
    setState(() {
      _from = null;
      _to = null;
      _patientFilter = null;
      _methodFilter = null;
      _statusFilter = null;
    });
  }

  void _handleExport(String value, List<ClinicTransaction> filtered, num revenue, int patientCount) async {
    if (_exporting) return;
    setState(() => _exporting = true);

    try {
      switch (value) {
        case 'pdf':
          await ExportUtils.exportPdf(
            transactions: filtered,
            totalRevenue: revenue,
            totalTransactions: filtered.length,
            uniquePatients: patientCount,
            fromDate: _from,
            toDate: _to,
          );
          break;
        case 'excel':
          await ExportUtils.exportExcel(
            transactions: filtered,
            totalRevenue: revenue,
            totalTransactions: filtered.length,
            uniquePatients: patientCount,
            fromDate: _from,
            toDate: _to,
          );
          break;
        case 'csv':
          final csv = ExportUtils.generateCsv(filtered);
          _downloadFile(csv, 'transactions_report.csv', 'text/csv');
          break;
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _downloadFile(String content, String filename, String mimeType) {
    final bytes = utf8.encode(content);
    downloadFile(bytes, filename, mimeType);
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionsProvider);
    final transactions =
        transactionsAsync.valueOrNull ?? const <ClinicTransaction>[];
    final filtered = _applyFilters(transactions);
    final revenue = filtered
        .where((t) => t.status != 'Refunded' && t.status != 'Cancelled')
        .fold<num>(0, (sum, t) => sum + t.totalAmount);

    final today = DateTime.now();
    final todayCount =
        filtered.where((t) {
          return t.datetime.year == today.year &&
              t.datetime.month == today.month &&
              t.datetime.day == today.day;
        }).length;

    final patientOptions = transactions.map((t) => t.patientName).toSet().toList()
      ..sort();
    final methods = transactions.map((t) => t.paymentMethod).toSet().toList()
      ..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Transactions Report',
                      style: GoogleFonts.fredoka(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: AdminColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    _from != null || _to != null
                        ? '${_from == null ? 'All dates' : _dateFormat.format(_from!)} – ${_to == null ? 'present' : _dateFormat.format(_to!)}'
                        : 'All time',
                    style: GoogleFonts.nunito(
                        fontSize: 12, color: AdminColors.textMuted),
                  ),
                ],
              ),
              _buildExportButton(filtered, revenue, patientOptions.length),
            ],
          ),
          const SizedBox(height: 24),
          _buildStatCards(filtered.length, revenue, todayCount,
              patientOptions.length),
          const SizedBox(height: 24),
          _buildFilterPanel(patientOptions, methods),
          const SizedBox(height: 24),
          SizedBox(
            height: 470,
            child: _buildReportTable(context, filtered),
          ),
        ],
      ),
    );
  }

  List<ClinicTransaction> _applyFilters(List<ClinicTransaction> all) {
    return all.where((t) {
      if (_from != null && t.datetime.isBefore(_from!)) return false;
      if (_to != null && t.datetime.isAfter(_to!)) return false;
      if (_patientFilter != null && t.patientName != _patientFilter) return false;
      if (_methodFilter != null && t.paymentMethod != _methodFilter) return false;
      if (_statusFilter != null && t.status != _statusFilter) return false;
      return true;
    }).toList();
  }

  Widget _buildExportButton(List<ClinicTransaction> filtered, num revenue, int patientCount) {
    return PopupMenuButton<String>(
      onSelected: (value) => _handleExport(value, filtered, revenue, patientCount),
      enabled: !_exporting,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AdminColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_exporting)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(Icons.download_outlined, size: 16, color: AdminColors.textSecondary),
            const SizedBox(width: 6),
            Text(_exporting ? 'Exporting...' : 'Export',
                style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AdminColors.textSecondary)),
            if (!_exporting) ...[
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down,
                  size: 16, color: AdminColors.textMuted),
            ],
          ],
        ),
      ),
      itemBuilder: (context) => [
        PopupMenuItem(
            value: 'csv',
            child: Row(children: [
              Icon(Icons.table_chart, size: 16, color: Colors.green[700]),
              const SizedBox(width: 8),
              Text('Export CSV', style: GoogleFonts.nunito(fontSize: 13)),
            ])),
        PopupMenuItem(
            value: 'pdf',
            child: Row(children: [
              Icon(Icons.picture_as_pdf, size: 16, color: Colors.red[500]),
              const SizedBox(width: 8),
              Text('Export PDF', style: GoogleFonts.nunito(fontSize: 13)),
            ])),
        PopupMenuItem(
            value: 'excel',
            child: Row(children: [
              Icon(Icons.grid_on, size: 16, color: Colors.green[800]),
              const SizedBox(width: 8),
              Text('Export Excel', style: GoogleFonts.nunito(fontSize: 13)),
            ])),
      ],
    );
  }

  Widget _buildStatCards(int count, num revenue, int todayCount, int patients) {
    final cards = [
      MetricCard(
        label: 'Total Sales',
        value: Formatters.currency(revenue),
        icon: Icons.payments_outlined,
        iconColor: const Color(0xFF10B981),
        change: 'filtered',
        isPositive: true,
      ),
      MetricCard(
        label: 'Transactions',
        value: count.toString(),
        icon: Icons.receipt_long_outlined,
        iconColor: const Color(0xFF8C5858),
        change: 'records',
        isPositive: true,
      ),
      MetricCard(
        label: 'Today',
        value: todayCount.toString(),
        icon: Icons.today_outlined,
        iconColor: const Color(0xFFD97706),
        change: 'transactions',
        isPositive: true,
      ),
      MetricCard(
        label: 'Patients',
        value: patients.toString(),
        icon: Icons.group_outlined,
        iconColor: const Color(0xFFDC2626),
        change: 'with receipts',
        isPositive: true,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossCount =
            constraints.maxWidth > 1000 ? 4 : constraints.maxWidth > 600 ? 2 : 1;
        return GridView.count(
          crossAxisCount: crossCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: crossCount == 4 ? 2.0 : crossCount == 2 ? 2.2 : 2.5,
          children: cards,
        );
      },
    );
  }

  Widget _buildFilterPanel(List<String> patientOptions, List<String> methods) {
    return AdminCard(
      radius: 16,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final crossCount = constraints.maxWidth > 900
                  ? 5
                  : constraints.maxWidth > 600
                      ? 3
                      : constraints.maxWidth > 400
                          ? 2
                          : 1;
              return GridView.count(
                crossAxisCount: crossCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 3.0,
                children: [
                  _buildFilterField(
                      'From', _from == null ? 'All dates' : _dateFormat.format(_from!),
                      isDate: true, onTap: _pickFrom),
                  _buildFilterField(
                      'To', _to == null ? 'All dates' : _dateFormat.format(_to!),
                      isDate: true, onTap: _pickTo),
                  _buildFilterDropdown(
                    'Patient',
                    patientOptions,
                    value: _patientFilter,
                    onChanged: (v) => setState(() => _patientFilter = v),
                  ),
                  _buildFilterDropdown(
                    'Payment Method',
                    methods,
                    value: _methodFilter,
                    onChanged: (v) => setState(() => _methodFilter = v),
                  ),
                  _buildStatusFilter(),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _clearFilters,
                child: Text('Clear',
                    style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted)),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _runReport,
                icon: const Icon(Icons.play_arrow, size: 14),
                label: Text('Run Report',
                    style: GoogleFonts.nunito(
                        fontSize: 13, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterField(String label, String hint,
      {bool isDate = false, VoidCallback? onTap}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminColors.textSecondary)),
        const SizedBox(height: 4),
        InkWell(
          onTap: onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AdminColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(hint,
                      style: GoogleFonts.nunito(
                          fontSize: 12, color: AdminColors.textMuted)),
                ),
                if (isDate)
                  const Icon(Icons.calendar_today_outlined,
                      size: 16, color: AdminColors.textMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterDropdown(
    String label,
    List<String> items, {
    String? value,
    ValueChanged<String?>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminColors.textSecondary)),
        const SizedBox(height: 4),
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              isDense: true,
              hint: Text('Select',
                  style:
                      GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted)),
              value: value,
              items: [
                DropdownMenuItem(value: null, child: Text('All',
                    style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted))),
                ...items.map((e) => DropdownMenuItem(
                    value: e, child: Text(e, style: GoogleFonts.nunito(fontSize: 12)))),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Status',
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminColors.textSecondary)),
        const SizedBox(height: 4),
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              isDense: true,
              hint: Text('Select',
                  style:
                      GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted)),
              value: _statusFilter,
              items: [
                DropdownMenuItem(value: null, child: Text('All',
                    style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted))),
                ...['Paid', 'Pending', 'Refunded', 'Cancelled'].map((s) =>
                    DropdownMenuItem(
                        value: s,
                        child: Text(s, style: GoogleFonts.nunito(fontSize: 12)))),
              ],
              onChanged: (v) => setState(() => _statusFilter = v),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReportTable(
      BuildContext context, List<ClinicTransaction> transactions) {
    final rows = transactions.map((t) {
      return {
        'id': t.id,
        'patientId': t.patientId,
        'reference': t.reference ?? '',
        'datetime': _datetimeFormat.format(t.datetime),
        'patientName': t.patientName,
        'description': t.description,
        'amount': t.totalAmount,
        'method': t.paymentMethod,
        'status': t.status,
      };
    }).toList();

    return AdminCard(
      radius: 16,
      padding: EdgeInsets.zero,
      child: MommoDataTable(
        pageSize: 5,
        columns: [
          MommoTableColumn(
            label: 'Receipt',
            sortKey: 'id',
            flex: 2,
            sortable: true,
            cellBuilder: (row, value) => Text(
              value.toString(),
              style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.textPrimary),
            ),
          ),
          MommoTableColumn(
            label: 'Date & Time',
            sortKey: 'datetime',
            flex: 3,
            sortable: true,
            cellBuilder: (row, value) => Text(
              value.toString(),
              style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textSecondary),
            ),
          ),
          MommoTableColumn(
            label: 'Patient',
            sortKey: 'patientName',
            flex: 2,
            cellBuilder: (row, value) => Text(
              value.toString(),
              style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.textPrimary),
            ),
          ),
          MommoTableColumn(
            label: 'Description',
            sortKey: 'description',
            flex: 3,
            cellBuilder: (row, value) => Text(
              value.toString(),
              style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          MommoTableColumn(
            label: 'Amount',
            sortKey: 'amount',
            flex: 1,
            cellBuilder: (row, value) => Text(
              Formatters.currency((value as num?) ?? 0),
              style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.primary),
            ),
          ),
          MommoTableColumn(
            label: 'Method',
            sortKey: 'method',
            flex: 1,
            cellBuilder: (row, value) => Text(
              value.toString(),
              style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textSecondary),
            ),
          ),
          MommoTableColumn(
            label: 'Status',
            sortKey: 'status',
            flex: 1,
            cellBuilder: (row, value) => _statusBadge(value.toString()),
          ),
          MommoTableColumn(
            label: 'Action',
            sortKey: 'action',
            width: 60,
          ),
        ],
        rows: rows,
        onRowAction: (row, action) {
          if (action == 'view') {
            final txn = transactions
                .firstWhere((t) => t.id == row['id'], orElse: () => transactions.first);
            _showTransactionDetailDialog(context, txn);
          }
        },
        rowActions: (row) => const [
          PopupMenuItem(
            value: 'view',
            child: Row(children: [
              Icon(Icons.receipt_long_outlined, size: 16),
              SizedBox(width: 8),
              Text('View receipt'),
            ]),
          ),
        ],
        emptyStateMessage: 'No transactions found',
      ),
    );
  }

  Widget _statusBadge(String status) {
    (Color, Color) colors() {
      return switch (status) {
        'Paid' => (const Color(0xFFD1FAE5), const Color(0xFF047857)),
        'Pending' => (const Color(0xFFDBEAFE), const Color(0xFF1D4ED8)),
        'Refunded' || 'Cancelled' =>
          (const Color(0xFFFFE4E6), const Color(0xFFBE123C)),
        _ => (const Color(0xFFF3F4F6), const Color(0xFF6B7280)),
      };
    }

    final (bg, fg) = colors();
    return Badge(
      label: status,
      backgroundColor: bg,
      foregroundColor: fg,
      radius: 20,
    );
  }

  void _showTransactionDetailDialog(BuildContext context, ClinicTransaction txn) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.receipt_long_outlined,
                size: 20, color: AdminColors.primary),
            const SizedBox(width: 8),
            Text('Receipt ${txn.id}',
                style: GoogleFonts.nunito(
                    fontSize: 16, fontWeight: FontWeight.w800)),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('Date & Time', _datetimeFormat.format(txn.datetime)),
              _detailRow('Patient', txn.patientName),
              _detailRow('Payment Method', txn.paymentMethod),
              if (txn.reference != null) _detailRow('Reference', txn.reference!),
              if (txn.amountPaid != null) ...[
                _detailRow('Amount Paid', Formatters.currency(txn.amountPaid!)),
                _detailRow('Change', Formatters.currency(txn.changeAmount ?? 0)),
              ],
              _detailRow('Status', txn.status),
              const Divider(height: 18),
              ...txn.items.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('${item.name} (x${item.quantity})',
                              style: GoogleFonts.nunito(
                                  fontSize: 12, color: AdminColors.textSecondary)),
                        ),
                        Text(Formatters.currency(item.total),
                            style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AdminColors.textPrimary)),
                      ],
                    ),
                  )),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('TOTAL',
                      style: GoogleFonts.fredoka(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.primary)),
                  Text(Formatters.currency(txn.totalAmount),
                      style: GoogleFonts.fredoka(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.primary)),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: GoogleFonts.nunito(
                    fontSize: 12, color: AdminColors.textMuted)),
          ),
          Expanded(
            child: Text(value,
                style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
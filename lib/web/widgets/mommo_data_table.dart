import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/theme/admin_colors.dart';

class MommoDataTable extends StatefulWidget {
  final List<MommoTableColumn> columns;
  final List<Map<String, dynamic>> rows;
  final List<PopupMenuEntry<String>> Function(Map<String, dynamic> row)? rowActions;
  final void Function(Map<String, dynamic> row, String action)? onRowAction;
  final void Function(Map<String, dynamic> row)? onRowTap;
  final int pageSize;
  final String emptyStateMessage;
  final Widget? emptyStateIcon;
  final bool showSearch;
  final String searchHint;
  final Widget? header;
  final List<Widget>? toolbar;

  const MommoDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.rowActions,
    this.onRowAction,
    this.onRowTap,
    this.pageSize = 10,
    this.emptyStateMessage = 'No data found',
    this.emptyStateIcon,
    this.showSearch = false,
    this.searchHint = 'Search...',
    this.header,
    this.toolbar,
  });

  @override
  State<MommoDataTable> createState() => _MommoDataTableState();
}

class _MommoDataTableState extends State<MommoDataTable> {
  int _currentPage = 1;
  String _sortKey = '';
  bool _sortAscending = true;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredRows {
    if (_searchQuery.isEmpty) return widget.rows;
    return widget.rows.where((row) {
      return row.values.any((value) =>
          value.toString().toLowerCase().contains(_searchQuery.toLowerCase()));
    }).toList();
  }

  List<Map<String, dynamic>> get _sortedRows {
    final rows = List<Map<String, dynamic>>.from(_filteredRows);
    if (_sortKey.isEmpty) return rows;
    rows.sort((a, b) {
      final aVal = a[_sortKey]?.toString() ?? '';
      final bVal = b[_sortKey]?.toString() ?? '';
      final cmp = aVal.compareTo(bVal);
      return _sortAscending ? cmp : -cmp;
    });
    return rows;
  }

  List<Map<String, dynamic>> get _paginatedRows {
    final sorted = _sortedRows;
    final start = (_currentPage - 1) * widget.pageSize;
    final end = start + widget.pageSize;
    if (start >= sorted.length) return [];
    return sorted.sublist(start, end.clamp(0, sorted.length));
  }

  int get _totalPages => (_sortedRows.length / widget.pageSize).ceil().clamp(1, 999);

  int get _totalRows => _sortedRows.length;

  void _onSort(String key) {
    setState(() {
      if (_sortKey == key) {
        _sortAscending = !_sortAscending;
      } else {
        _sortKey = key;
        _sortAscending = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (widget.header != null || widget.toolbar != null || widget.showSearch)
          _buildToolbar(),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AdminColors.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AdminColors.cardBorder),
            ),
            child: Column(
              children: [
                _buildHeaderRow(),
                Expanded(
                  child: _paginatedRows.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          itemCount: _paginatedRows.length,
                          itemBuilder: (context, index) =>
                              _buildBodyRow(_paginatedRows[index], index),
                        ),
                ),
                if (_totalRows > 0)
                  MommoTablePagination(
                    currentPage: _currentPage,
                    totalPages: _totalPages,
                    totalRows: _totalRows,
                    pageSize: widget.pageSize,
                    onPageChanged: (page) => setState(() => _currentPage = page),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToolbar() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          if (widget.header != null) ...[
            widget.header!,
            const SizedBox(width: 16),
          ],
          if (widget.showSearch)
            Expanded(
              child: Container(
                height: 38,
                decoration: BoxDecoration(
                  color: AdminColors.cardBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AdminColors.cardBorder),
                ),
                child: TextField(
                  controller: _searchController,
                  style: GoogleFonts.nunito(fontSize: 13),
                  onChanged: (v) => setState(() {
                    _searchQuery = v;
                    _currentPage = 1;
                  }),
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    hintStyle: GoogleFonts.nunito(
                        color: AdminColors.textMuted, fontSize: 13),
                    prefixIcon: const Icon(Icons.search,
                        size: 18, color: AdminColors.textMuted),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear,
                                size: 16, color: AdminColors.textMuted),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                                _currentPage = 1;
                              });
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
          if (widget.toolbar != null) ...[
            if (widget.showSearch) const SizedBox(width: 12),
            ...widget.toolbar!,
          ],
        ],
      ),
    );
  }

  Widget _buildHeaderRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: AdminColors.pageBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(bottom: BorderSide(color: AdminColors.divider)),
      ),
      child: Row(
        children: widget.columns.map((col) {
          if (col.flex != null) {
            return Expanded(
              flex: col.flex!,
              child: _buildHeaderCell(col),
            );
          }
          return SizedBox(width: col.width, child: _buildHeaderCell(col));
        }).toList(),
      ),
    );
  }

  Widget _buildHeaderCell(MommoTableColumn col) {
    final isSorted = _sortKey == col.sortKey;
    if (!col.sortable) {
      return Text(
        col.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AdminColors.textMuted,
        ),
      );
    }
    return InkWell(
      onTap: () => _onSort(col.sortKey),
      child: Row(
        children: [
          Flexible(
            child: Text(
              col.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSorted ? AdminColors.primary : AdminColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            isSorted
                ? (_sortAscending ? Icons.arrow_upward : Icons.arrow_downward)
                : Icons.unfold_more,
            size: 14,
            color: isSorted ? AdminColors.primary : AdminColors.textMuted,
          ),
        ],
      ),
    );
  }

  Widget _buildBodyRow(Map<String, dynamic> row, int index) {
    final isLast = index == _paginatedRows.length - 1;
    return InkWell(
      onTap: widget.onRowTap != null ? () => widget.onRowTap!(row) : null,
      hoverColor: AdminColors.pageBg.withValues(alpha: 0.4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : const Border(
                  bottom: BorderSide(color: AdminColors.divider)),
        ),
        child: Row(
          children: [
            ...widget.columns.map((col) {
              Widget cell;
              if ((col.sortKey == 'actions' || col.sortKey == 'action') &&
                  widget.rowActions != null) {
                cell = PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: Icon(Icons.more_vert,
                      size: 18, color: AdminColors.textMuted),
                  onSelected: (value) =>
                      widget.onRowAction?.call(row, value),
                  itemBuilder: (context) => widget.rowActions!(row),
                );
              } else {
                final value = row[col.sortKey];
                cell = col.cellBuilder != null
                    ? col.cellBuilder!(row, value)
                    : Text(
                        value?.toString() ?? '',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: AdminColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      );
              }
              if (col.flex != null) {
                return Expanded(flex: col.flex!, child: cell);
              }
              return SizedBox(width: col.width, child: cell);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          widget.emptyStateIcon ??
              Icon(Icons.inbox_outlined,
                  size: 48, color: AdminColors.textLight),
          const SizedBox(height: 12),
          Text(
            widget.emptyStateMessage,
            style: GoogleFonts.nunito(
                fontSize: 14, color: AdminColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class MommoTableColumn {
  final String label;
  final String sortKey;
  final bool sortable;
  final int? flex;
  final double? width;
  final Widget Function(Map<String, dynamic> row, dynamic value)? cellBuilder;

  const MommoTableColumn({
    required this.label,
    required this.sortKey,
    this.sortable = false,
    this.flex,
    this.width,
    this.cellBuilder,
  });
}

// ── Pagination ──────────────────────────────────────────────
class MommoTablePagination extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalRows;
  final int pageSize;
  final ValueChanged<int> onPageChanged;

  const MommoTablePagination({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalRows,
    required this.pageSize,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final start = ((currentPage - 1) * pageSize) + 1;
    final end = (currentPage * pageSize).clamp(0, totalRows);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AdminColors.divider))),
      child: Row(
        children: [
          Text(
            'Showing $start-$end of $totalRows',
            style: GoogleFonts.nunito(
                fontSize: 13, color: AdminColors.textMuted),
          ),
          const Spacer(),
          _buildPageButton(
            icon: Icons.chevron_left,
            enabled: currentPage > 1,
            onTap: () => onPageChanged(currentPage - 1),
          ),
          const SizedBox(width: 4),
          ..._buildPageNumbers(),
          const SizedBox(width: 4),
          _buildPageButton(
            icon: Icons.chevron_right,
            enabled: currentPage < totalPages,
            onTap: () => onPageChanged(currentPage + 1),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPageNumbers() {
    final pages = <Widget>[];
    final visiblePages = _getVisiblePages();

    for (int i = 0; i < visiblePages.length; i++) {
      final page = visiblePages[i];
      if (page == -1) {
        pages.add(Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text('...',
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AdminColors.textMuted)),
        ));
      } else {
        pages.add(_buildNumberButton(page));
        if (i < visiblePages.length - 1) {
          pages.add(const SizedBox(width: 4));
        }
      }
    }
    return pages;
  }

  List<int> _getVisiblePages() {
    if (totalPages <= 7) {
      return List.generate(totalPages, (i) => i + 1);
    }

    final pages = <int>[];
    pages.add(1);

    if (currentPage > 3) pages.add(-1);

    final start = (currentPage - 1).clamp(2, totalPages - 1);
    final end = (currentPage + 1).clamp(2, totalPages - 1);

    for (int i = start; i <= end; i++) {
      pages.add(i);
    }

    if (currentPage < totalPages - 2) pages.add(-1);

    pages.add(totalPages);
    return pages;
  }

  Widget _buildNumberButton(int page) {
    final isSelected = page == currentPage;
    return GestureDetector(
      onTap: () => onPageChanged(page),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: isSelected ? AdminColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Center(
          child: Text(
            '$page',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : AdminColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? AdminColors.cardBg : AdminColors.pageBg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: enabled ? AdminColors.border : AdminColors.divider),
        ),
        child: Icon(
          icon,
          size: 18,
          color:
              enabled ? AdminColors.textSecondary : AdminColors.textMuted,
        ),
      ),
    );
  }
}

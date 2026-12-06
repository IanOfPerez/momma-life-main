import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/article.dart';
import 'package:mommolife/web/screens/articles/article_data.dart';
import 'package:mommolife/web/widgets/mommo_data_table.dart';
import 'package:mommolife/web/widgets/ui/admin_card.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';

class ArticlesScreen extends ConsumerStatefulWidget {
  const ArticlesScreen({super.key});

  @override
  ConsumerState<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends ConsumerState<ArticlesScreen> {
  String _statusFilter = 'All';
  String _visibilityFilter = 'All';
  bool _isTableView = true;

  List<Map<String, dynamic>> get _filteredArticles {
    final articles =
        ref.watch(articlesProvider).valueOrNull ?? const <Article>[];
    return articles.where((a) {
      final matchesStatus =
          _statusFilter == 'All' || a.status == _statusFilter;
      final matchesVisibility = _visibilityFilter == 'All' ||
          a.visibility == _visibilityFilter;
      return matchesStatus && matchesVisibility;
    }).map(cmsRowFromArticle).toList();
  }

  void _viewArticle(Map<String, dynamic> article) {
    context.go('/admin/articles/${article['id']}');
  }

  void _editArticle(Map<String, dynamic> article) {
    context.go('/admin/articles/${article['id']}/edit');
  }

  Article? _entity(String id) {
    final list = ref.read(articlesProvider).valueOrNull ?? const <Article>[];
    for (final a in list) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<void> _publishArticle(Map<String, dynamic> article) async {
    final current = _entity(article['id'].toString());
    if (current == null) return;
    await ref.read(articlesRepositoryProvider).saveArticle(
          current.copyWith(
            status: 'published',
            publishedAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );
    _showSnack('"${article['title']}" published.');
  }

  void _toggleArchive(Map<String, dynamic> article) {
    final isRestore = article['status'] == 'archived';
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          isRestore ? 'Restore Article?' : 'Archive Article?',
          style: GoogleFonts.fredoka(fontSize: 18, color: AdminColors.textPrimary),
        ),
        content: Text(
          isRestore
              ? 'Move "${article['title']}" back to an active status?'
              : 'Archive "${article['title']}"? It will no longer appear as a published post.',
          style: GoogleFonts.nunito(fontSize: 14, color: AdminColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              final current = _entity(article['id'].toString());
              if (current != null) {
                await ref.read(articlesRepositoryProvider).saveArticle(
                      current.copyWith(
                        status: isRestore ? 'draft' : 'archived',
                        updatedAt: DateTime.now(),
                      ),
                    );
              }
              if (context.mounted) Navigator.pop(context);
              _showSnack(
                  isRestore ? 'Article restored.' : 'Article archived.');
            },
            child: Text(
              isRestore ? 'Restore' : 'Archive',
              style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isRestore ? AdminColors.success : const Color(0xFFD97706)),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteArticle(Map<String, dynamic> article) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('Delete Article',
            style: GoogleFonts.fredoka(fontSize: 18, color: AdminColors.textPrimary)),
        content: Text(
          'Are you sure you want to permanently delete "${article['title']}"?',
          style: GoogleFonts.nunito(fontSize: 14, color: AdminColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              await ref
                  .read(articlesRepositoryProvider)
                  .deleteArticle(article['id'].toString());
              if (context.mounted) Navigator.pop(context);
              _showSnack('Article deleted.');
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

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AdminColors.textPrimary,
        content: Text(message,
            style: GoogleFonts.nunito(fontSize: 13, color: Colors.white)),
        duration: const Duration(seconds: 2),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Articles',
                  style: GoogleFonts.fredoka(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: AdminColors.textPrimary)),
              ElevatedButton.icon(
                onPressed: () => context.go('/admin/articles/new'),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('New Article'),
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
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatusTab('All'),
              const SizedBox(width: 4),
              _buildStatusTab('draft'),
              const SizedBox(width: 4),
              _buildStatusTab('scheduled'),
              const SizedBox(width: 4),
              _buildStatusTab('published'),
              const SizedBox(width: 4),
              _buildStatusTab('archived'),
              const Spacer(),
              _buildVisibilityFilter(),
              const SizedBox(width: 12),
              _buildViewToggle(),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isTableView
                ? _buildTableView()
                : _buildCardView(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusTab(String value) {
    final label = value == 'All' ? 'All' : statusLabel(value);
    final isActive = _statusFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _statusFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AdminColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border:
              Border.all(color: isActive ? AdminColors.primary : AdminColors.cardBorder),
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

  Widget _buildVisibilityFilter() {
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
          value: _visibilityFilter,
          isDense: true,
          isExpanded: true,
          style: GoogleFonts.nunito(
              fontSize: 13, color: AdminColors.textSecondary),
          items: ['All', 'public', 'private', 'members_only']
              .map((s) => DropdownMenuItem(
                    value: s,
                    child: Text(s == 'All' ? 'All Visibility' : visibilityLabel(s)),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _visibilityFilter = v);
          },
        ),
      ),
    );
  }

  Widget _buildViewToggle() {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToggleBtn(Icons.table_rows, _isTableView,
              () => setState(() => _isTableView = true)),
          Container(width: 1, color: AdminColors.divider),
          _buildToggleBtn(Icons.grid_view, !_isTableView,
              () => setState(() => _isTableView = false)),
        ],
      ),
    );
  }

  Widget _buildToggleBtn(IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 38,
        height: 38,
        child: Icon(icon,
            size: 18,
            color: isActive ? AdminColors.primary : AdminColors.textMuted),
      ),
    );
  }

  Widget _buildTableView() {
    return MommoDataTable(
      showSearch: true,
      searchHint: 'Search articles...',
      columns: [
        MommoTableColumn(
          label: 'Article',
          sortKey: 'title',
          flex: 4,
          sortable: true,
          cellBuilder: (row, value) => _articleCell(row),
        ),
        MommoTableColumn(
          label: 'Category',
          sortKey: 'categoryId',
          flex: 2,
          sortable: true,
          cellBuilder: (row, value) => _categoryCell(row),
        ),
        MommoTableColumn(
          label: 'Author',
          sortKey: 'authorId',
          flex: 2,
          sortable: true,
          cellBuilder: (row, value) => Text(
                authorName(row['authorId'].toString()),
                style: GoogleFonts.nunito(
                    fontSize: 12, color: AdminColors.textMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        ),
        MommoTableColumn(
          label: 'Status',
          sortKey: 'status',
          flex: 1,
          sortable: true,
          cellBuilder: (row, value) => ArticleStatusBadge(
              status: row['status'].toString()),
        ),
        MommoTableColumn(
          label: 'Visibility',
          sortKey: 'visibility',
          flex: 2,
          sortable: true,
          cellBuilder: (row, value) => ArticleVisibilityBadge(
              visibility: row['visibility'].toString()),
        ),
        MommoTableColumn(
          label: 'Published',
          sortKey: 'publishedAt',
          flex: 2,
          sortable: true,
          cellBuilder: (row, value) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  formatDate(row['publishedAt'].toString()),
                  style: GoogleFonts.nunito(
                      fontSize: 12, color: AdminColors.textMuted),
                ),
              ),
        ),
        const MommoTableColumn(label: 'Actions', sortKey: 'actions', width: 100),
      ],
      rows: _filteredArticles,
      onRowTap: (row) => _viewArticle(row),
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
      if (row['status'] != 'published' && row['status'] != 'archived')
        const PopupMenuItem(
            value: 'publish',
            child: Row(children: [
              Icon(Icons.publish, size: 16, color: AdminColors.success),
              SizedBox(width: 8),
              Text('Publish', style: TextStyle(color: AdminColors.success))
            ])),
      PopupMenuItem(
            value: row['status'] == 'archived' ? 'restore' : 'archive',
            child: Row(children: [
              Icon(row['status'] == 'archived' ? Icons.restore : Icons.archive,
                  size: 16),
              const SizedBox(width: 8),
              Text(row['status'] == 'archived' ? 'Restore' : 'Archive')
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
            _viewArticle(row);
            break;
          case 'edit':
            _editArticle(row);
            break;
          case 'publish':
            _publishArticle(row);
            break;
          case 'archive':
          case 'restore':
            _toggleArchive(row);
            break;
          case 'delete':
            _deleteArticle(row);
            break;
        }
      },
      emptyStateMessage: 'No articles found',
    );
  }

  Widget _articleCell(Map<String, dynamic> row) {
    return Row(
      children: [
        ArticleImage(
          url: row['featuredImage'].toString(),
          width: 44,
          height: 40,
          borderRadius: 8,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      row['title'].toString(),
                      style: GoogleFonts.nunito(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (row['isFeatured'] == true) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.star, size: 14, color: const Color(0xFFF59E0B)),
                  ],
                  if (row['isPinned'] == true) ...[
                    const SizedBox(width: 2),
                    const Icon(Icons.push_pin,
                        size: 14, color: AdminColors.primary),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '/${row['slug']}',
                style: GoogleFonts.nunito(
                    fontSize: 10, color: AdminColors.textLight),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryCell(Map<String, dynamic> row) {
    final id = row['categoryId'].toString();
    final cats =
        ref.watch(articleCategoriesProvider).valueOrNull ?? const [];
    var label = id;
    for (final c in cats) {
      if (c.id == id) {
        label = c.name;
        break;
      }
    }
    return Badge(
      label: label,
      backgroundColor: const Color(0xFFF8ECE9),
      foregroundColor: AdminColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      radius: 12,
    );
  }

  Widget _buildCardView() {
    final articles = _filteredArticles;
    if (articles.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 48, color: AdminColors.textLight),
            const SizedBox(height: 12),
            Text('No articles found',
                style: GoogleFonts.nunito(
                    fontSize: 14, color: AdminColors.textMuted)),
          ],
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1100
            ? 3
            : constraints.maxWidth > 700
                ? 2
                : 1;
        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.05,
          children: articles.map((a) => _buildArticleCard(a)).toList(),
        );
      },
    );
  }

  Widget _buildArticleCard(Map<String, dynamic> article) {
    final isArchived = article['status'] == 'archived';
    return AdminCard(
      radius: 16,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      boxShadow: [
        BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 2)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            Stack(
              children: [
                ArticleImage(
                  url: article['featuredImage'].toString(),
                  height: 130,
                  width: double.infinity,
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      article['categoryId'].toString(),
                      style: GoogleFonts.nunito(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: ArticleStatusBadge(
                      status: article['status'].toString()),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          article['title'].toString(),
                          style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AdminColors.textPrimary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (article['isFeatured'] == true) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.star,
                            size: 16, color: Color(0xFFF59E0B)),
                      ],
                      if (article['isPinned'] == true) ...[
                        const SizedBox(width: 2),
                        const Icon(Icons.push_pin,
                            size: 16, color: AdminColors.primary),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    article['excerpt'].toString(),
                    style: GoogleFonts.nunito(
                        fontSize: 12, color: AdminColors.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AdminColors.divider),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          authorName(article['authorId'].toString()),
                          style: GoogleFonts.nunito(
                              fontSize: 11, color: AdminColors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ArticleVisibilityBadge(
                          visibility: article['visibility'].toString()),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.calendar_today,
                          size: 12, color: AdminColors.textLight),
                      const SizedBox(width: 5),
                      Text(
                        isArchived
                            ? 'Reviewed ${formatDate(article['updatedAt'].toString())}'
                            : '${formatDate(article['publishedAt'].toString())} · ${statusLabel(article['status'].toString())}',
                        style: GoogleFonts.nunito(
                            fontSize: 11, color: AdminColors.textLight),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
  }
}
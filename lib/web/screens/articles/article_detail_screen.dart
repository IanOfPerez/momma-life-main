import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/web/screens/articles/article_data.dart';

class ArticleDetailScreen extends ConsumerStatefulWidget {
  final String articleId;

  const ArticleDetailScreen({super.key, required this.articleId});

  @override
  ConsumerState<ArticleDetailScreen> createState() =>
      _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends ConsumerState<ArticleDetailScreen> {
  Map<String, dynamic>? get _article {
    final list = ref.watch(articlesProvider).valueOrNull ?? [];
    for (final a in list) {
      if (a.id == widget.articleId) return cmsRowFromArticle(a);
    }
    return null;
  }

  void _deleteArticle() {
    final article = _article;
    if (article == null) return;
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
                  .deleteArticle(widget.articleId);
              if (context.mounted) {
                Navigator.pop(context);
                context.go('/admin/articles');
              }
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
    final article = _article;
    if (article == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTopBar(article),
              const SizedBox(height: 16),
              _buildHero(article),
              const SizedBox(height: 20),
              _buildBody(article),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(Map<String, dynamic> article) {
    return Row(
      children: [
        InkWell(
          onTap: () => context.go('/admin/articles'),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.chevron_left, size: 20, color: AdminColors.primary),
                const SizedBox(width: 4),
                Text(
                  'Articles',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        OutlinedButton.icon(
          onPressed: () => context.go('/admin/articles/${article['id']}/edit'),
          icon: const Icon(Icons.edit_outlined, size: 15),
          label: const Text('Edit'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AdminColors.primary,
            side: const BorderSide(color: AdminColors.primary),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: _deleteArticle,
          icon: const Icon(Icons.delete_outline, size: 15),
          label: const Text('Delete'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AdminColors.error,
            side: const BorderSide(color: AdminColors.error),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildHero(Map<String, dynamic> article) {
    return Stack(
      children: [
        ArticleImage(
          url: article['heroImage'].toString(),
          height: 240,
          width: double.infinity,
          borderRadius: 16,
        ),
        Positioned(
          top: 14,
          left: 14,
          child: ArticleStatusBadge(status: article['status'].toString()),
        ),
        Positioned(
          top: 14,
          right: 14,
          child: ArticleVisibilityBadge(
              visibility: article['visibility'].toString()),
        ),
      ],
    );
  }

  Widget _buildBody(Map<String, dynamic> article) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _headerChip(Icons.category_outlined,
                  article['categoryId'].toString()),
              _headerChip(Icons.star,
                  article['isFeatured'] == true ? 'Featured' : 'Not Featured'),
              _headerChip(Icons.push_pin,
                  article['isPinned'] == true ? 'Pinned' : 'Not Pinned'),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            article['title'].toString(),
            style: GoogleFonts.fredoka(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                height: 1.2,
                color: AdminColors.textPrimary),
          ),
          const SizedBox(height: 10),
          Text(
            article['excerpt'].toString(),
            style: GoogleFonts.nunito(
                fontSize: 15,
                fontStyle: FontStyle.italic,
                height: 1.5,
                color: AdminColors.textSecondary),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AdminColors.divider),
          const SizedBox(height: 16),
          _buildMetaCard(article),
          const SizedBox(height: 24),
          _buildContent(article['content'].toString()),
        ],
      ),
    );
  }

  Widget _headerChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF8ECE9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AdminColors.primary),
          const SizedBox(width: 5),
          Text(label,
              style: GoogleFonts.nunito(
                  fontSize: 11, fontWeight: FontWeight.w600, color: AdminColors.primary)),
        ],
      ),
    );
  }

  Widget _buildMetaCard(Map<String, dynamic> article) {
    final authorId = article['authorId'].toString();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.pageBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 700;
          final author = Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFF3E8FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person, size: 20, color: Color(0xFF9333EA)),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(authorName(authorId),
                      style: GoogleFonts.nunito(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.textPrimary)),
                  Text(authorRole(authorId),
                      style: GoogleFonts.nunito(
                          fontSize: 11, color: AdminColors.textMuted)),
                ],
              ),
            ],
          );
          final details = Wrap(
            spacing: 20,
            runSpacing: 10,
            children: [
              _metaItem(Icons.add_circle_outline,
                  'Created', formatDate(article['createdAt'].toString())),
              _metaItem(Icons.edit_calendar,
                  'Updated', formatDate(article['updatedAt'].toString())),
              _metaItem(Icons.event,
                  'Published', formatDate(article['publishedAt'].toString())),
              _metaItem(Icons.link,
                  'Slug', '/${article['slug']}'),
            ],
          );
          if (wide) {
            return Row(
              children: [
                author,
                const SizedBox(width: 20),
                const VerticalDivider(width: 1),
                const SizedBox(width: 20),
                Expanded(child: details),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              author,
              const SizedBox(height: 14),
              const Divider(height: 1, color: AdminColors.divider),
              const SizedBox(height: 14),
              details,
            ],
          );
        },
      ),
    );
  }

  Widget _metaItem(IconData icon, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AdminColors.primaryLight),
        const SizedBox(width: 6),
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 11, color: AdminColors.textMuted)),
        const SizedBox(width: 6),
        Text(value,
            style: GoogleFonts.nunito(
                fontSize: 12, fontWeight: FontWeight.w700, color: AdminColors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
      ],
    );
  }

  Widget _buildContent(String content) {
    final paragraphs = content
        .split('\n')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: paragraphs
          .map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(
                  p,
                  style: GoogleFonts.nunito(
                      fontSize: 15.5,
                      height: 1.7,
                      color: AdminColors.textSecondary),
                ),
              ))
          .toList(),
    );
  }
}
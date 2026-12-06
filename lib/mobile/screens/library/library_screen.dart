import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/domain/entities/article.dart';
import 'package:mommolife/mobile/models/journal_entry.dart';
import 'package:mommolife/mobile/screens/journal/add_journal_sheet.dart';
import 'package:mommolife/mobile/screens/journal/view_all_journals_screen.dart';
import 'package:mommolife/mobile/screens/library/article_detail_screen.dart';
import 'package:mommolife/mobile/widgets/journal_section.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final patientId = ref.watch(mobilePatientIdProvider);
    final journalsAsync = ref.watch(journalsForPatientProvider(patientId));
    final entries = journalsAsync.valueOrNull ?? const <JournalEntry>[];
    final articles = (ref.watch(articlesProvider).valueOrNull ??
            const <Article>[])
        .where((a) => a.status == 'published')
        .toList();
    final filtered = _query.trim().isEmpty
        ? articles
        : articles
            .where((a) =>
                a.title.toLowerCase().contains(_query.toLowerCase()) ||
                a.excerpt.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    final featured = articles.isNotEmpty ? articles.first : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (featured != null) ...[
            _buildFeatured(featured),
            const SizedBox(height: 14),
          ],
          JournalSection(
            entries: entries,
            onViewAll: _viewAll,
            onLogEntry: _addEntry,
          ),
          const SizedBox(height: 14),
          _buildSearch(),
          const SizedBox(height: 16),
          Text(
            'Articles',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            Text(
              'No articles yet.',
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted),
            )
          else
            ...filtered.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _articleCard(a),
                )),
        ],
      ),
    );
  }

  void _openArticle(Article article) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MobileArticleDetailScreen(article: article),
      ),
    );
  }

  void _addEntry() {
    AddJournalSheet.show(
      context,
      onSaved: (entry) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Logged "${entry.mood}" entry!',
              style: GoogleFonts.inter(fontSize: 12),
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      },
    );
  }

  void _viewAll() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ViewAllJournalsScreen(),
      ),
    );
  }

  Widget _buildFeatured(Article article) {
    return GestureDetector(
      onTap: () => _openArticle(article),
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (article.coverImage != null && article.coverImage!.isNotEmpty)
              Image.network(
                article.coverImage!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    Container(color: AppColors.dustyRose.withValues(alpha: 0.3)),
              )
            else
              Container(color: AppColors.dustyRose.withValues(alpha: 0.3)),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.6),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.warmBrown.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Featured Article',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      article.excerpt,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      onChanged: (v) => setState(() => _query = v),
      style: GoogleFonts.inter(
        fontSize: 12,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: 'Search articles...',
        hintStyle: GoogleFonts.inter(
          fontSize: 12,
          color: AppColors.textMuted,
        ),
        prefixIcon: const Icon(
          Icons.search,
          color: AppColors.textMuted,
          size: 18,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.dustyRose),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.dustyRose),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.warmBrown),
        ),
      ),
    );
  }

  Widget _articleCard(Article article) {
    return GestureDetector(
      onTap: () => _openArticle(article),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.blush,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.menu_book_outlined,
                  color: AppColors.warmBrown, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    article.excerpt,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/article.dart';
import 'package:mommolife/web/screens/articles/article_data.dart';
import 'package:mommolife/web/widgets/ui/themed_switch.dart';

class ArticleEditScreen extends ConsumerStatefulWidget {
  final String? articleId;

  const ArticleEditScreen({super.key, this.articleId});

  bool get isEdit => articleId != null;

  @override
  ConsumerState<ArticleEditScreen> createState() => _ArticleEditScreenState();
}

class _ArticleEditScreenState extends ConsumerState<ArticleEditScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _slugController;
  late final TextEditingController _excerptController;
  late final TextEditingController _contentController;
  late final TextEditingController _featuredImageController;
  late final TextEditingController _heroImageController;

  late String _authorId;
  late String _categoryId;
  late String _status;
  late String _visibility;
  late bool _isFeatured;
  late bool _isPinned;
  DateTime? _publishedAt;
  bool _hydrated = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _slugController = TextEditingController();
    _excerptController = TextEditingController();
    _contentController = TextEditingController();
    _featuredImageController = TextEditingController();
    _heroImageController = TextEditingController();
    _authorId = articleAuthors.first['id']!.toString();
    _categoryId = '';
    _status = 'draft';
    _visibility = 'public';
    _isFeatured = false;
    _isPinned = false;
    _publishedAt = null;
    _createdAt = null;
  }

  DateTime? _createdAt;

  void _hydrate(Article a) {
    _titleController.text = a.title;
    _slugController.text = a.slug;
    _excerptController.text = a.excerpt;
    _contentController.text = a.content;
    _featuredImageController.text = a.coverImage ?? '';
    _heroImageController.text = a.heroImage ?? '';
    _authorId = a.authorId.isNotEmpty ? a.authorId : articleAuthors.first['id']!.toString();
    _categoryId = a.categoryId;
    _status = a.status;
    _visibility = a.visibility;
    _isFeatured = a.isFeatured;
    _isPinned = a.isPinned;
    _publishedAt = a.publishedAt;
    _createdAt = a.createdAt;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _slugController.dispose();
    _excerptController.dispose();
    _contentController.dispose();
    _featuredImageController.dispose();
    _heroImageController.dispose();
    super.dispose();
  }

  String _slugify(String text) {
    final slug = text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug;
  }

  void _generateSlug() {
    setState(() {
      _slugController.text = _slugify(_titleController.text);
    });
  }

  Future<void> _pickPublishDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _publishedAt ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      helpText: _status == 'scheduled' ? 'Scheduled publish date' : 'Publish date',
    );
    if (picked != null) {
      setState(() => _publishedAt = picked);
    }
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showSnack('Article title is required.');
      return;
    }
    final slug = _slugController.text.trim().isEmpty
        ? _slugify(title)
        : _slugController.text.trim();
    if (slug.isEmpty) {
      _showSnack('Please enter a valid slug.');
      return;
    }
    DateTime? publishedAt = _publishedAt;
    if (_status == 'published' || _status == 'scheduled') {
      publishedAt ??= DateTime.now();
    }
    final now = DateTime.now();
    final id = widget.isEdit
        ? widget.articleId!
        : 'art-${now.millisecondsSinceEpoch}';
    final article = Article(
      id: id,
      title: title,
      slug: slug,
      excerpt: _excerptController.text.trim(),
      content: _contentController.text.trim(),
      categoryId: _categoryId,
      coverImage: _featuredImageController.text.trim(),
      heroImage: _heroImageController.text.trim(),
      authorId: _authorId,
      status: _status,
      visibility: _visibility,
      isFeatured: _isFeatured,
      isPinned: _isPinned,
      publishedAt: publishedAt,
      createdAt: now,
      updatedAt: now,
    );
    await ref.read(articlesRepositoryProvider).saveArticle(article);
    _showSnack(widget.isEdit ? 'Article updated.' : 'Article created.');
    if (mounted) context.go('/admin/articles/${article.id}');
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
    if (widget.isEdit && !_hydrated) {
      final list = ref.watch(articlesProvider).valueOrNull;
      if (list != null) {
        for (final a in list) {
          if (a.id == widget.articleId) {
            _hydrated = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _hydrate(a));
            });
            break;
          }
        }
      }
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTopBar(),
              const SizedBox(height: 20),
              _buildForm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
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
        ElevatedButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save_outlined, size: 15),
          label: Text(widget.isEdit ? 'Save Changes' : 'Create Article'),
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
    );
  }

  Widget _buildForm() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final main = _buildMainColumn();
        final side = _buildSideColumn();
        if (constraints.maxWidth > 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: main),
              const SizedBox(width: 20),
              Expanded(flex: 2, child: side),
            ],
          );
        }
        return Column(
          children: [
            main,
            const SizedBox(height: 20),
            side,
          ],
        );
      },
    );
  }

  Widget _buildMainColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCard(
          title: 'Content',
          icon: Icons.article_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildField('Title', _titleController,
                  'e.g. How to Eat Healthy During Pregnancy',
                  maxLines: 2),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: _buildField(
                        'Slug', _slugController, 'e.g. how-to-eat-healthy'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _generateSlug,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminColors.primary,
                      side: const BorderSide(color: AdminColors.primary),
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      textStyle:
                          GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Generate'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildField('Excerpt', _excerptController,
                  'Short summary shown in article cards and listings',
                  maxLines: 3),
              const SizedBox(height: 16),
              _buildField('Content', _contentController,
                  'Write the full article body here...', maxLines: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSideColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCard(
          title: 'Publishing',
          icon: Icons.rocket_launch_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDropdown('Status', _status, articleStatuses,
                  (v) => setState(() => _status = v),
                  (s) => statusLabel(s)),
              const SizedBox(height: 16),
              _buildDropdown('Visibility', _visibility, articleVisibilities,
                  (v) => setState(() => _visibility = v),
                  (v) => visibilityLabel(v)),
              const SizedBox(height: 16),
              _buildPublishDateField(),
              const SizedBox(height: 8),
              _buildSwitch('Featured article',
                  'Shows a featured star and appears in featured sections',
                  _isFeatured, (v) => setState(() => _isFeatured = v)),
              const SizedBox(height: 4),
              _buildSwitch('Pin to top',
                  'Keeps this article at the top of listings',
                  _isPinned, (v) => setState(() => _isPinned = v)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildCard(
          title: 'Media',
          icon: Icons.image_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildImageField('Hero / Header Image', _heroImageController,
                  'Banner shown at the top of the article', height: 120),
              const SizedBox(height: 16),
              _buildImageField('Featured Image', _featuredImageController,
                  'Thumbnail used in listings', height: 90),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildCard(
          title: 'Organization',
          icon: Icons.category_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDropdown('Author', _authorId,
                  articleAuthors.map((a) => a['id'].toString()).toList(),
                  (v) => setState(() => _authorId = v),
                  (v) => authorName(v)),
              const SizedBox(height: 16),
              _buildDropdown('Category', _categoryId, _categoryIds(),
                  (v) => setState(() => _categoryId = v),
                  _categoryLabel),
            ],
          ),
        ),
        if (widget.isEdit) ...[
          const SizedBox(height: 20),
          _buildCard(
            title: 'Timestamps',
            icon: Icons.schedule_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildReadonlyRow(
                    'Created',
                    formatDate(_createdAt == null
                        ? ''
                        : DateFormat('yyyy-MM-dd').format(_createdAt!))),
                const SizedBox(height: 10),
                _buildReadonlyRow(
                    'Last updated',
                    formatDate(_createdAt == null
                        ? ''
                        : DateFormat('yyyy-MM-dd').format(_createdAt!))),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPublishDateField() {
    final isRelevant = _status == 'published' || _status == 'scheduled';
    final label = _status == 'scheduled' ? 'Scheduled date' : 'Publish date';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: GoogleFonts.nunito(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AdminColors.textMuted,
                letterSpacing: 0.5)),
        const SizedBox(height: 6),
        InkWell(
          onTap: isRelevant ? _pickPublishDate : null,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isRelevant ? AdminColors.pageBg : AdminColors.pageBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AdminColors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today,
                    size: 14,
                    color: isRelevant
                        ? AdminColors.primary
                        : AdminColors.textLight),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _publishedAt == null
                        ? (widget.isEdit && !isRelevant
                            ? 'Not set'
                            : _status == 'published'
                                ? 'Publish immediately'
                                : 'Pick a date')
                        : formatDate(
                            DateFormat('yyyy-MM-dd').format(_publishedAt!)),
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: isRelevant
                          ? AdminColors.textPrimary
                          : AdminColors.textLight,
                    ),
                  ),
                ),
                if (_publishedAt != null && isRelevant)
                  GestureDetector(
                    onTap: () => setState(() => _publishedAt = null),
                    child: Icon(Icons.close,
                        size: 14, color: AdminColors.textMuted),
                  ),
              ],
            ),
          ),
        ),
        if (!isRelevant && widget.isEdit)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Set when you schedule or publish.',
              style: GoogleFonts.nunito(fontSize: 10, color: AdminColors.textLight),
            ),
          ),
      ],
    );
  }

  Widget _buildSwitch(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AdminColors.textPrimary)),
              Text(subtitle,
                  style: GoogleFonts.nunito(
                      fontSize: 11, color: AdminColors.textMuted)),
            ],
          ),
        ),
        ThemedSwitch(
          value: value,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildImageField(String label, TextEditingController controller,
      String hint, {required double height}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: GoogleFonts.nunito(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AdminColors.textMuted,
                letterSpacing: 0.5)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          onChanged: (_) => setState(() {}),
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
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
        const SizedBox(height: 8),
        ArticleImage(
          url: controller.text.trim(),
          height: height,
          width: double.infinity,
          borderRadius: 10,
        ),
      ],
    );
  }

  Widget _buildField(String label, TextEditingController controller, String hint,
      {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: GoogleFonts.nunito(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AdminColors.textMuted,
                letterSpacing: 0.5)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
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
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
      ],
    );
  }

  List<String> _categoryIds() {
    final cats = ref.watch(articleCategoriesProvider).valueOrNull ?? [];
    if (cats.isEmpty) return articleCategories;
    return cats.map((c) => c.id).toList();
  }

  String _categoryLabel(String id) {
    final cats = ref.watch(articleCategoriesProvider).valueOrNull ?? [];
    for (final c in cats) {
      if (c.id == id) return c.name;
    }
    return id;
  }

  Widget _buildDropdown(String label, String value, List<String> items,
      ValueChanged<String> onChanged, String Function(String) labelFor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: GoogleFonts.nunito(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AdminColors.textMuted,
                letterSpacing: 0.5)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AdminColors.pageBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) && value.isNotEmpty ? value : null,
              isExpanded: true,
              isDense: true,
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AdminColors.textPrimary),
              items: items
                  .map((item) =>
                      DropdownMenuItem(value: item, child: Text(labelFor(item))))
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AdminColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.fredoka(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildReadonlyRow(String label, String value) {
    return Row(
      children: [
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 12, color: AdminColors.textMuted)),
        const Spacer(),
        Text(value,
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AdminColors.textPrimary)),
      ],
    );
  }
}
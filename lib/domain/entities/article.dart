/// Published article (Library / Education + web Article CMS).
///
/// Mirrors the Firestore `articles/{articleId}` doc.
library;

class ArticleCategory {
  final String id;
  final String name;
  final String? icon;

  const ArticleCategory({required this.id, required this.name, this.icon});

  factory ArticleCategory.fromMap(String id, Map<String, dynamic> map) =>
      ArticleCategory(
        id: id,
        name: map['name']?.toString() ?? '',
        icon: map['icon']?.toString(),
      );

  Map<String, dynamic> toMap() => {'name': name, 'icon': icon};
}

class Article {
  final String id;
  final String title;
  final String slug;
  final String excerpt;
  final String content;
  final String categoryId;
  final String? coverImage;
  final String? heroImage;
  final String authorId;
  final String status; // draft | scheduled | published | archived
  final String visibility;
  final bool isFeatured;
  final bool isPinned;
  final DateTime? publishedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Article({
    required this.id,
    required this.title,
    this.slug = '',
    this.excerpt = '',
    this.content = '',
    this.categoryId = '',
    this.coverImage,
    this.heroImage,
    this.authorId = '',
    this.status = 'draft',
    this.visibility = 'public',
    this.isFeatured = false,
    this.isPinned = false,
    this.publishedAt,
    this.createdAt,
    this.updatedAt,
  });

  Article copyWith({
    String? title,
    String? slug,
    String? excerpt,
    String? content,
    String? categoryId,
    String? coverImage,
    String? heroImage,
    String? authorId,
    String? status,
    String? visibility,
    bool? isFeatured,
    bool? isPinned,
    DateTime? publishedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      Article(
        id: id,
        title: title ?? this.title,
        slug: slug ?? this.slug,
        excerpt: excerpt ?? this.excerpt,
        content: content ?? this.content,
        categoryId: categoryId ?? this.categoryId,
        coverImage: coverImage ?? this.coverImage,
        heroImage: heroImage ?? this.heroImage,
        authorId: authorId ?? this.authorId,
        status: status ?? this.status,
        visibility: visibility ?? this.visibility,
        isFeatured: isFeatured ?? this.isFeatured,
        isPinned: isPinned ?? this.isPinned,
        publishedAt: publishedAt ?? this.publishedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory Article.fromMap(String id, Map<String, dynamic> map) {
    final title = map['title']?.toString() ?? '';
    final slug = map['slug']?.toString() ?? '';
    return Article(
      id: id,
      title: title,
      slug: slug.isNotEmpty ? slug : _slugify(title),
      excerpt: map['excerpt']?.toString() ?? '',
      content: map['content']?.toString() ?? '',
      categoryId: map['categoryId']?.toString() ?? '',
      coverImage: (map['featuredImage'] ?? map['coverImage'])?.toString(),
      heroImage: map['heroImage']?.toString(),
      authorId: map['authorId']?.toString() ?? '',
      status: map['status']?.toString() ?? 'draft',
      visibility: map['visibility']?.toString() ?? 'public',
      isFeatured: map['isFeatured'] as bool? ?? false,
      isPinned: map['isPinned'] as bool? ?? false,
      publishedAt: _toDateTime(map['publishedAt']),
      createdAt: _toDateTime(map['createdAt']),
      updatedAt: _toDateTime(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'slug': slug,
        'excerpt': excerpt,
        'content': content,
        'categoryId': categoryId,
        'coverImage': coverImage,
        'featuredImage': coverImage,
        'heroImage': heroImage,
        'authorId': authorId,
        'status': status,
        'visibility': visibility,
        'isFeatured': isFeatured,
        'isPinned': isPinned,
        'publishedAt': publishedAt,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };
}

String _slugify(String text) {
  return text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}

DateTime? _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return null;
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return DateTime.tryParse(value.toString());
  }
}

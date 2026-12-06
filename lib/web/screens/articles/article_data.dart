import 'package:flutter/material.dart' hide Badge;
import 'package:intl/intl.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/article.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';

const articleCategories = [
  'Prenatal Care',
  'Postnatal Care',
  'Nutrition',
  'Labor & Delivery',
  'Newborn Care',
  'Parenting',
];

const articleAuthors = [
  {'id': '1', 'name': 'Dr. Ana Santos', 'role': 'Obstetrician'},
  {'id': '2', 'name': 'Dr. Maria Reyes', 'role': 'Pediatrician'},
  {'id': '3', 'name': 'Nurse Joy Bautista', 'role': 'Nurse Midwife'},
];

const articleStatuses = ['draft', 'scheduled', 'published', 'archived'];

const articleVisibilities = ['public', 'private', 'members_only'];

List<Map<String, dynamic>> articlesData = [
  {
    'id': '1',
    'title': 'How to Eat Healthy During Pregnancy',
    'slug': 'how-to-eat-healthy-during-pregnancy',
    'excerpt':
        'A practical guide to balanced nutrition for you and your baby across all three trimesters.',
    'content':
        'Eating well during pregnancy is one of the most important gifts you can give your growing baby. Your body needs more vitamins, minerals, and calories to support the many changes taking place.\n\nAim for a colorful plate every meal. Include a lean protein, a whole grain, plenty of fruits and vegetables, and a source of healthy fat. Foods rich in folate, iron, calcium, and omega-3 fatty acids deserve extra attention in your weekly meal plan.\n\nStay hydrated throughout the day and limit caffeine. Small, frequent meals can help with nausea in the first trimester and heartburn in the third.',
    'featuredImage': 'https://picsum.photos/seed/mommo-nutrition/600/400',
    'heroImage': 'https://picsum.photos/seed/mommo-nutrition-hero/1400/600',
    'authorId': '1',
    'categoryId': 'Nutrition',
    'createdAt': '2025-04-10',
    'updatedAt': '2025-04-18',
    'status': 'published',
    'publishedAt': '2025-04-12',
    'isFeatured': true,
    'isPinned': true,
    'visibility': 'public',
  },
  {
    'id': '2',
    'title': "Understanding Your Baby's Growth in the Third Trimester",
    'slug': 'baby-growth-third-trimester',
    'excerpt':
        'What to expect week by week as your baby gains weight and prepares for birth.',
    'content':
        'The third trimester is a period of rapid brain development and steady weight gain. By week 32 your baby may weigh around 1.7 kilograms and is starting to practice breathing, sucking, and blinking.\n\nExpect more pronounced kicks, hiccups, and stronger sleep-wake cycles. It is common to feel increased pressure and discomfort as your baby settles into a head-down position.\n\nTrack your baby\'s movements and raise any concerns with your care provider. Your clinic will monitor growth through ultrasound measurements and fundal height checks.',
    'featuredImage': 'https://picsum.photos/seed/mommo-growth/600/400',
    'heroImage': 'https://picsum.photos/seed/mommo-growth-hero/1400/600',
    'authorId': '2',
    'categoryId': 'Prenatal Care',
    'createdAt': '2025-04-22',
    'updatedAt': '2025-04-22',
    'status': 'scheduled',
    'publishedAt': '2025-05-05',
    'isFeatured': false,
    'isPinned': false,
    'visibility': 'members_only',
  },
  {
    'id': '3',
    'title': 'Postpartum Recovery: What to Expect',
    'slug': 'postpartum-recovery-what-to-expect',
    'excerpt':
        'A gentle overview of the physical and emotional changes during the fourth trimester.',
    'content':
        'The weeks after childbirth bring a wave of physical and emotional transitions. Your body begins healing immediately, and every woman\'s recovery timeline looks a little different.\n\nExpect vaginal bleeding, called lochia, which gradually lightens over the first few weeks. Perineal discomfort can be soothed with cold packs, sitz baths, and prescribed pain relief.\n\nReach out to your clinic for support with breastfeeding, sleep, and postpartum mood changes. You are not alone, and help is always available.',
    'featuredImage': 'https://picsum.photos/seed/mommo-postpartum/600/400',
    'heroImage': 'https://picsum.photos/seed/mommo-postpartum-hero/1400/600',
    'authorId': '3',
    'categoryId': 'Postnatal Care',
    'createdAt': '2025-03-28',
    'updatedAt': '2025-04-01',
    'status': 'published',
    'publishedAt': '2025-03-30',
    'isFeatured': false,
    'isPinned': false,
    'visibility': 'public',
  },
  {
    'id': '4',
    'title': 'Birth Plans: A Step-by-Step Guide',
    'slug': 'birth-plans-step-by-step-guide',
    'excerpt':
        'How to write a flexible birth plan that reflects your preferences and medical needs.',
    'content':
        'A birth plan is a conversation starter, not a contract. It helps you communicate your preferences for labor, delivery, and immediate postpartum care.\n\nStart by listing your wishes around pain relief, movement during labor, who you want present, and how you would like to feed your baby after birth.\n\nReview the plan with your midwife or doctor at a prenatal visit, and keep it flexible in case medical circumstances change.',
    'featuredImage': 'https://picsum.photos/seed/mommo-birthplan/600/400',
    'heroImage': 'https://picsum.photos/seed/mommo-birthplan-hero/1400/600',
    'authorId': '1',
    'categoryId': 'Labor & Delivery',
    'createdAt': '2025-05-01',
    'updatedAt': '2025-05-01',
    'status': 'draft',
    'publishedAt': '',
    'isFeatured': false,
    'isPinned': false,
    'visibility': 'private',
  },
  {
    'id': '5',
    'title': 'Newborn Screening: Why It Matters',
    'slug': 'newborn-screening-why-it-matters',
    'excerpt':
        'The simple blood test that catches rare but serious conditions in the first days of life.',
    'content':
        'Newborn screening is a simple blood test, usually taken from the heel, that can detect rare but serious metabolic conditions before they cause harm.\n\nTesting is most accurate between 24 and 48 hours after birth. For many conditions, early detection with dietary changes or medication leads to entirely normal development.\n\nAsk your clinic about newborn screening, hearing testing, and the timing that works best for your baby.',
    'featuredImage': 'https://picsum.photos/seed/mommo-newborn/600/400',
    'heroImage': 'https://picsum.photos/seed/mommo-newborn-hero/1400/600',
    'authorId': '2',
    'categoryId': 'Newborn Care',
    'createdAt': '2025-02-15',
    'updatedAt': '2025-02-20',
    'status': 'published',
    'publishedAt': '2025-02-17',
    'isFeatured': true,
    'isPinned': false,
    'visibility': 'public',
  },
  {
    'id': '6',
    'title': 'Gentle Parenting Tips for New Mothers',
    'slug': 'gentle-parenting-tips-new-mothers',
    'excerpt':
        'Simple, research-backed approaches to bonding and communicating with your newborn.',
    'content':
        'Gentle parenting begins long before your child can talk. It starts with noticing the cues your baby sends and responding with warmth and consistency.\n\nSkin-to-skin contact, responsive feeding, and calm, predictable routines help your newborn feel safe and secure.\n\nRemember to extend the same gentleness to yourself. Parenting is learned day by day, and asking for help when you need it is a strength.',
    'featuredImage': 'https://picsum.photos/seed/mommo-parenting/600/400',
    'heroImage': 'https://picsum.photos/seed/mommo-parenting-hero/1400/600',
    'authorId': '3',
    'categoryId': 'Parenting',
    'createdAt': '2025-01-08',
    'updatedAt': '2025-01-30',
    'status': 'archived',
    'publishedAt': '2025-01-10',
    'isFeatured': false,
    'isPinned': false,
    'visibility': 'private',
  },
];

Map<String, dynamic>? findArticle(String id) {
  for (final article in articlesData) {
    if (article['id'] == id) return article;
  }
  return null;
}

Map<String, dynamic> cmsRowFromArticle(Article a) {
  String iso(DateTime? d) =>
      d == null ? '' : DateFormat('yyyy-MM-dd').format(d);
  return {
    'id': a.id,
    'title': a.title,
    'slug': a.slug,
    'excerpt': a.excerpt,
    'content': a.content,
    'featuredImage': a.coverImage ?? '',
    'heroImage': a.heroImage ?? '',
    'authorId': a.authorId,
    'categoryId': a.categoryId,
    'createdAt': iso(a.createdAt),
    'updatedAt': iso(a.updatedAt),
    'status': a.status,
    'publishedAt': iso(a.publishedAt),
    'isFeatured': a.isFeatured,
    'isPinned': a.isPinned,
    'visibility': a.visibility,
  };
}

String authorName(String id) {
  for (final author in articleAuthors) {
    if (author['id'] == id) return author['name'].toString();
  }
  return 'Unknown';
}

String authorRole(String id) {
  for (final author in articleAuthors) {
    if (author['id'] == id) return author['role'].toString();
  }
  return '';
}

String statusLabel(String status) {
  return switch (status) {
    'draft' => 'Draft',
    'scheduled' => 'Scheduled',
    'published' => 'Published',
    'archived' => 'Archived',
    _ => status,
  };
}

String visibilityLabel(String visibility) {
  return switch (visibility) {
    'public' => 'Public',
    'private' => 'Private',
    'members_only' => 'Members Only',
    _ => visibility,
  };
}

String formatDate(String iso, {String emptyValue = '—'}) {
  if (iso.isEmpty) return emptyValue;
  final date = DateTime.tryParse(iso);
  if (date == null) return iso;
  return DateFormat('MMM d, yyyy').format(date);
}

String todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

class ArticleStatusBadge extends StatelessWidget {
  final String status;

  const ArticleStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      'published' => Badge(
          label: statusLabel(status),
          backgroundColor: AdminColors.successBg,
          foregroundColor: AdminColors.success,
        ),
      'scheduled' => Badge(
          label: statusLabel(status),
          backgroundColor: const Color(0xFFE8F0FE),
          foregroundColor: AdminColors.chartBlue,
        ),
      'archived' => Badge(
          label: statusLabel(status),
          backgroundColor: AdminColors.pageBg,
          foregroundColor: AdminColors.textMuted,
        ),
      _ => Badge(
          label: statusLabel(status),
          backgroundColor: AdminColors.pageBg,
          foregroundColor: AdminColors.textSecondary,
        ),
    };
  }
}

class ArticleVisibilityBadge extends StatelessWidget {
  final String visibility;
  final Widget? leading;
  final Widget? trailing;

  const ArticleVisibilityBadge({
    super.key,
    required this.visibility,
    this.leading,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return switch (visibility) {
      'public' => Badge(
          label: visibilityLabel(visibility),
          leading: leading,
          trailing: trailing,
          backgroundColor: const Color(0xFFE8F5EC),
          foregroundColor: const Color(0xFF1E7A42),
        ),
      'members_only' => Badge(
          label: visibilityLabel(visibility),
          leading: leading,
          trailing: trailing,
          backgroundColor: const Color(0xFFF3E8FF),
          foregroundColor: const Color(0xFF9333EA),
        ),
      _ => Badge(
          label: visibilityLabel(visibility),
          leading: leading,
          trailing: trailing,
          backgroundColor: const Color(0xFFFDF0EC),
          foregroundColor: const Color(0xFFB45309),
        ),
    };
  }
}

class ArticleImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  const ArticleImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 0,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: AdminColors.pageBg,
      alignment: Alignment.center,
      child: Icon(Icons.article_outlined, color: AdminColors.textLight, size: 28),
    );

    Widget image;
    if (url.isEmpty) {
      image = placeholder;
    } else {
      image = Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => placeholder,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: image,
      ),
    );
  }
}
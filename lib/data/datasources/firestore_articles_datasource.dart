import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mommolife/domain/entities/article.dart';

/// Firestore datasource for `articles` + `article_categories` with a small
/// in-memory demo seed (mock-data mode).
class FirestoreArticlesDataSource {
  static const _articles = 'articles';
  static const _categories = 'article_categories';

  FirebaseFirestore? _firestore;
  final List<Article> _articleMemory = [];
  final List<ArticleCategory> _categoryMemory = [];
  final _articlesController = StreamController<List<Article>>.broadcast();
  final _categoriesController =
      StreamController<List<ArticleCategory>>.broadcast();

  FirestoreArticlesDataSource() {
    try {
      _firestore = FirebaseFirestore.instance;
    } catch (_) {
      _firestore = null;
    }
    _seedDemo();
  }

  Stream<List<ArticleCategory>> watchCategories() async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_categories)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => ArticleCategory.fromMap(d.id, d.data()))
              .toList());
      return;
    }
    yield _categoryMemory;
    yield* _categoriesController.stream.map((_) => _categoryMemory);
  }

  Stream<List<Article>> watchArticles() async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_articles)
          .snapshots()
          .map((snap) {
        final list = snap.docs
            .map((d) => Article.fromMap(d.id, d.data()))
            .toList();
        list.sort((a, b) {
          final aAt = a.publishedAt ?? a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bAt = b.publishedAt ?? b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bAt.compareTo(aAt);
        });
        return list;
      });
      return;
    }
    yield _articleMemory;
    yield* _articlesController.stream.map((_) => _articleMemory);
  }

  Future<void> saveArticle(Article article) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_articles)
          .doc(article.id)
          .set(article.toMap(), SetOptions(merge: true));
      return;
    }
    final index = _articleMemory.indexWhere((a) => a.id == article.id);
    if (index >= 0) {
      _articleMemory[index] = article;
    } else {
      _articleMemory.insert(0, article);
    }
    _articlesController.add(_articleMemory);
  }

  Future<void> deleteArticle(String articleId) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore.collection(_articles).doc(articleId).delete();
      return;
    }
    _articleMemory.removeWhere((a) => a.id == articleId);
    _articlesController.add(_articleMemory);
  }

  void _seedDemo() {
    _categoryMemory
      ..add(const ArticleCategory(id: 'cat-nutrition', name: 'Nutrition'))
      ..add(const ArticleCategory(id: 'cat-wellness', name: 'Wellness'))
      ..add(const ArticleCategory(id: 'cat-development', name: 'Baby Development'));

    final now = DateTime.now();
    _articleMemory.add(Article(
      id: 'article-1',
      title: 'Nutrition During Pregnancy',
      excerpt: 'Essential nutrients for a healthy pregnancy journey.',
      content: 'A balanced diet rich in folic acid, iron, and calcium...',
      categoryId: 'cat-nutrition',
      status: 'published',
      visibility: 'public',
      publishedAt: now.subtract(const Duration(days: 2)),
    ));
  }
}
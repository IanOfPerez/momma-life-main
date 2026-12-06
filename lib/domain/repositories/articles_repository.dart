import 'package:mommolife/domain/entities/article.dart';

abstract interface class ArticlesRepository {
  Stream<List<ArticleCategory>> watchCategories();
  Stream<List<Article>> watchArticles();

  Future<void> saveArticle(Article article);
  Future<void> deleteArticle(String articleId);
}
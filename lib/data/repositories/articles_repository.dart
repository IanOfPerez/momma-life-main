import 'package:mommolife/data/datasources/firestore_articles_datasource.dart';
import 'package:mommolife/domain/entities/article.dart';
import 'package:mommolife/domain/repositories/articles_repository.dart';

class FirestoreArticlesRepository implements ArticlesRepository {
  final FirestoreArticlesDataSource _dataSource;

  FirestoreArticlesRepository(this._dataSource);

  @override
  Stream<List<ArticleCategory>> watchCategories() =>
      _dataSource.watchCategories();

  @override
  Stream<List<Article>> watchArticles() => _dataSource.watchArticles();

  @override
  Future<void> saveArticle(Article article) => _dataSource.saveArticle(article);

  @override
  Future<void> deleteArticle(String articleId) =>
      _dataSource.deleteArticle(articleId);
}
import '../../../../core/services/api_service.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/book.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../models/book_model.dart';

class HomeRepositoryImpl implements CatalogRepository {
  @override
  Future<Result<List<Book>>> getFeatured() async {
    try {
      final response = await ApiService.getFeaturedBooks();
      final List booksJson = response['data'];
      final books = _mapJsonToBooks(booksJson);
      return Result.success(books);
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<String>>> getCategories() async {
    try {
      final categories = await ApiService.getCategories();
      return Result.success(categories);
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<Book>>> getCatalog({
    String? category,
    String? sortBy,
    int page = 1,
    int limit = 10,
    String? searchQuery,
    String? persona,
    bool exploreAll = false,
  }) async {
    try {
      final response = await ApiService.getBooks(
        page: page,
        limit: limit,
        category: category,
        sortBy: sortBy,
        searchQuery: searchQuery,
        persona: persona,
        exploreAll: exploreAll,
      );
      final List booksJson = response['data'];
      final books = _mapJsonToBooks(booksJson);
      return Result.success(books);
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  List<Book> _mapJsonToBooks(List booksJson) {
    return booksJson
        .map(
          (json) => BookModel.fromJson(Map<String, dynamic>.from(json as Map)),
        )
        .toList();
  }
}

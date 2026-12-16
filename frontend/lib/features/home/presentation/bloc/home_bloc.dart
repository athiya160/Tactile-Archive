import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/book.dart';
import '../../domain/usecases/get_catalog_books.dart';
import '../../domain/usecases/get_categories.dart';
import '../../domain/usecases/get_featured_books.dart';
import '../../domain/usecases/watch_favorite_ids.dart';
import '../../../book_details/domain/usecases/toggle_favorite.dart';
import '../../../../core/data/mock_catalog_datasource.dart';

// --- Events ---
abstract class HomeEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class HomeStarted extends HomeEvent {
  final String? initialCategory;
  final String? initialSearchQuery;
  final String? persona;
  final bool exploreAll;
  HomeStarted({
    this.initialCategory,
    this.initialSearchQuery,
    this.persona,
    this.exploreAll = false,
  });

  @override
  List<Object?> get props => [
    initialCategory,
    initialSearchQuery,
    persona,
    exploreAll,
  ];
}

class HomeCategorySelected extends HomeEvent {
  final String category;
  HomeCategorySelected(this.category);
  @override
  List<Object?> get props => [category];
}

class HomeSortChanged extends HomeEvent {
  final String sortBy;
  HomeSortChanged(this.sortBy);
  @override
  List<Object?> get props => [sortBy];
}

class HomeSearchChanged extends HomeEvent {
  final String query;
  HomeSearchChanged(this.query);
  @override
  List<Object?> get props => [query];
}

class HomeLoadMore extends HomeEvent {}

class HomePageRequested extends HomeEvent {
  final int page;
  HomePageRequested(this.page);
  @override
  List<Object?> get props => [page];
}

class HomeFavoriteToggled extends HomeEvent {
  final String bookId;
  HomeFavoriteToggled(this.bookId);
  @override
  List<Object?> get props => [bookId];
}

class HomeFavoritesUpdated extends HomeEvent {
  final Set<String> favoriteIds;
  HomeFavoritesUpdated(this.favoriteIds);
  @override
  List<Object?> get props => [favoriteIds];
}

// --- States ---
abstract class HomeState extends Equatable {
  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {}

class HomeLoading extends HomeState {}

class HomeError extends HomeState {
  final String message;
  HomeError(this.message);
  @override
  List<Object?> get props => [message];
}

class HomeLoaded extends HomeState {
  final List<Book> featuredBooks;
  final List<String> categories;
  final List<Book> catalogBooks;
  final List<Book> newArrivals;
  final String selectedCategory;
  final String? sortBy;
  final String? searchQuery;
  final bool hasReachedMax;
  final int currentPage;
  final String? persona;
  final bool exploreAll;

  HomeLoaded({
    required this.featuredBooks,
    required this.categories,
    required this.catalogBooks,
    this.newArrivals = const [],
    required this.selectedCategory,
    this.sortBy,
    this.searchQuery,
    this.hasReachedMax = false,
    this.currentPage = 1,
    this.persona,
    this.exploreAll = false,
  });

  HomeLoaded copyWith({
    List<Book>? featuredBooks,
    List<String>? categories,
    List<Book>? catalogBooks,
    List<Book>? newArrivals,
    String? selectedCategory,
    String? sortBy,
    String? searchQuery,
    bool? hasReachedMax,
    int? currentPage,
    String? persona,
    bool? exploreAll,
  }) {
    return HomeLoaded(
      featuredBooks: featuredBooks ?? this.featuredBooks,
      categories: categories ?? this.categories,
      catalogBooks: catalogBooks ?? this.catalogBooks,
      newArrivals: newArrivals ?? this.newArrivals,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      sortBy: sortBy ?? this.sortBy,
      searchQuery: searchQuery ?? this.searchQuery,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
      persona: persona ?? this.persona,
      exploreAll: exploreAll ?? this.exploreAll,
    );
  }

  @override
  List<Object?> get props => [
    featuredBooks,
    categories,
    catalogBooks,
    newArrivals,
    selectedCategory,
    sortBy,
    searchQuery,
    hasReachedMax,
    currentPage,
    persona,
    exploreAll,
  ];
}

// --- Bloc ---
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetFeaturedBooks getFeaturedBooks;
  final GetCategories getCategories;
  final GetCatalogBooks getCatalogBooks;
  final ToggleFavorite toggleFavorite;
  final WatchFavoriteIds watchFavoriteIds;
  StreamSubscription? _favoritesSubscription;
  bool _usingMockCatalog = false;

  static final List<Book> _defaultMockBooks = MockCatalogDataSource.uniqueBooks;

  List<Book> _resolveCatalogOrFallback(
    dynamic result, {
    String? category,
    String? searchQuery,
    String? sortBy,
    String? persona,
    bool exploreAll = false,
  }) {
    final remoteBooks = (result.isSuccess && result.data != null)
        ? result.data! as List<Book>
        : <Book>[];
    final useFallback =
        !result.isSuccess || (remoteBooks.isEmpty && _usingMockCatalog);
    if (!useFallback) {
      return remoteBooks;
    }
    return MockCatalogDataSource.queryBooks(
      category: category,
      searchQuery: searchQuery,
      sortBy: sortBy,
      persona: persona,
      exploreAll: exploreAll,
    );
  }

  static final List<String> _defaultMockCategories =
      MockCatalogDataSource.categories;

  HomeBloc({
    required this.getFeaturedBooks,
    required this.getCategories,
    required this.getCatalogBooks,
    required this.toggleFavorite,
    required this.watchFavoriteIds,
  }) : super(HomeInitial()) {
    on<HomeStarted>(_onStarted);
    on<HomeCategorySelected>(_onCategorySelected);
    on<HomeSearchChanged>(_onSearchChanged);
    on<HomeSortChanged>(_onSortChanged);
    on<HomeLoadMore>(_onLoadMore);
    on<HomePageRequested>(_onPageRequested);
    on<HomeFavoriteToggled>(_onFavoriteToggled);
    on<HomeFavoritesUpdated>(_onFavoritesUpdated);

    _favoritesSubscription = watchFavoriteIds(NoParams()).listen((ids) {
      if (!isClosed) {
        add(HomeFavoritesUpdated(ids));
      }
    });
  }

  @override
  Future<void> close() {
    _favoritesSubscription?.cancel();
    return super.close();
  }

  Future<void> _onFavoritesUpdated(
    HomeFavoritesUpdated event,
    Emitter<HomeState> emit,
  ) async {
    final currentState = state;
    if (currentState is HomeLoaded) {
      final updatedFeatured = currentState.featuredBooks.map((b) {
        return b.copyWith(isFavorite: event.favoriteIds.contains(b.id));
      }).toList();

      final updatedCatalog = currentState.catalogBooks.map((b) {
        return b.copyWith(isFavorite: event.favoriteIds.contains(b.id));
      }).toList();

      final updatedNewArrivals = currentState.newArrivals.map((b) {
        return b.copyWith(isFavorite: event.favoriteIds.contains(b.id));
      }).toList();

      emit(
        currentState.copyWith(
          featuredBooks: updatedFeatured,
          catalogBooks: updatedCatalog,
          newArrivals: updatedNewArrivals,
        ),
      );
    }
  }

  Future<void> _onStarted(HomeStarted event, Emitter<HomeState> emit) async {
    emit(HomeLoading());
    final initialCategory = event.initialCategory ?? 'All Books';
    final hasSearch =
        event.initialSearchQuery != null &&
        event.initialSearchQuery!.trim().isNotEmpty;

    final results = await Future.wait([
      getFeaturedBooks(NoParams()),
      getCategories(NoParams()),
      getCatalogBooks(
        GetCatalogBooksParams(
          category: initialCategory == 'All Books' ? null : initialCategory,
          limit: hasSearch ? 20 : 24,
          searchQuery: hasSearch ? event.initialSearchQuery : null,
          persona: event.persona,
          exploreAll: event.exploreAll,
        ),
      ),
      if (!hasSearch)
        getCatalogBooks(
          GetCatalogBooksParams(
            sortBy: 'newest',
            limit: 12,
            persona: event.persona,
            exploreAll: event.exploreAll,
          ),
        ),
    ]);

    final featuredResult = results[0] as dynamic;
    final categoriesResult = results[1] as dynamic;
    final catalogResult = results[2] as dynamic;
    final newestResult = !hasSearch && results.length > 3
        ? results[3] as dynamic
        : null;

    final featured =
        (featuredResult.isSuccess &&
            featuredResult.data != null &&
            (featuredResult.data as List<Book>).isNotEmpty)
        ? featuredResult.data as List<Book>
        : _defaultMockBooks;

    final categories =
        (categoriesResult.isSuccess &&
            categoriesResult.data != null &&
            (categoriesResult.data as List<String>).isNotEmpty)
        ? categoriesResult.data as List<String>
        : _defaultMockCategories;

    final remoteCatalog =
        (catalogResult.isSuccess && catalogResult.data != null)
        ? catalogResult.data as List<Book>
        : <Book>[];

    _usingMockCatalog = remoteCatalog.isEmpty;

    final catalog = !_usingMockCatalog
        ? remoteCatalog
        : MockCatalogDataSource.queryBooks(
            category: initialCategory,
            searchQuery: hasSearch ? event.initialSearchQuery : null,
            persona: event.persona,
            exploreAll: event.exploreAll,
          );

    List<Book> newArrivals;
    if (newestResult != null &&
        newestResult.isSuccess &&
        newestResult.data != null &&
        (newestResult.data as List<Book>).isNotEmpty) {
      newArrivals = newestResult.data as List<Book>;
    } else if (catalog.isNotEmpty) {
      final sorted = List<Book>.from(catalog);
      sorted.sort((a, b) {
        final da = a.createdAt;
        final db = b.createdAt;
        if (da != null && db != null) return db.compareTo(da);
        return 0;
      });
      newArrivals = sorted.take(10).toList();
    } else {
      newArrivals = const [];
    }

    emit(
      HomeLoaded(
        featuredBooks: featured,
        categories: categories,
        catalogBooks: catalog,
        newArrivals: newArrivals,
        selectedCategory: initialCategory,
        searchQuery: hasSearch ? event.initialSearchQuery : null,
        persona: event.persona,
        exploreAll: event.exploreAll,
      ),
    );
  }

  Future<void> _onFavoriteToggled(
    HomeFavoriteToggled event,
    Emitter<HomeState> emit,
  ) async {
    final currentState = state;
    if (currentState is HomeLoaded) {
      final updatedFeatured = currentState.featuredBooks.map((b) {
        if (b.id == event.bookId) {
          return b.copyWith(isFavorite: !b.isFavorite);
        }
        return b;
      }).toList();

      final updatedCatalog = currentState.catalogBooks.map((b) {
        if (b.id == event.bookId) {
          return b.copyWith(isFavorite: !b.isFavorite);
        }
        return b;
      }).toList();

      final updatedNewArrivals = currentState.newArrivals.map((b) {
        if (b.id == event.bookId) {
          return b.copyWith(isFavorite: !b.isFavorite);
        }
        return b;
      }).toList();

      emit(
        currentState.copyWith(
          featuredBooks: updatedFeatured,
          catalogBooks: updatedCatalog,
          newArrivals: updatedNewArrivals,
        ),
      );

      await toggleFavorite(event.bookId);
    }
  }

  Future<void> _onCategorySelected(
    HomeCategorySelected event,
    Emitter<HomeState> emit,
  ) async {
    final currentState = state;
    if (currentState is HomeLoaded) {
      emit(HomeLoading());
      final result = await getCatalogBooks(
        GetCatalogBooksParams(
          category: event.category,
          sortBy: currentState.sortBy,
          searchQuery: currentState.searchQuery,
          persona: currentState.persona,
          exploreAll: currentState.exploreAll,
        ),
      );

      final books = _resolveCatalogOrFallback(
        result,
        category: event.category,
        searchQuery: currentState.searchQuery,
        sortBy: currentState.sortBy,
        persona: currentState.persona,
        exploreAll: currentState.exploreAll,
      );

      emit(
        currentState.copyWith(
          catalogBooks: books,
          selectedCategory: event.category,
          currentPage: 1,
          hasReachedMax: books.length < 10,
        ),
      );
    }
  }

  Future<void> _onSearchChanged(
    HomeSearchChanged event,
    Emitter<HomeState> emit,
  ) async {
    final currentState = state;
    if (currentState is HomeLoaded) {
      final result = await getCatalogBooks(
        GetCatalogBooksParams(
          category: currentState.selectedCategory,
          sortBy: currentState.sortBy,
          searchQuery: event.query,
          persona: currentState.persona,
          exploreAll: currentState.exploreAll,
        ),
      );

      final books = _resolveCatalogOrFallback(
        result,
        category: currentState.selectedCategory,
        searchQuery: event.query,
        sortBy: currentState.sortBy,
        persona: currentState.persona,
        exploreAll: currentState.exploreAll,
      );

      emit(
        currentState.copyWith(
          catalogBooks: books,
          searchQuery: event.query,
          currentPage: 1,
          hasReachedMax: books.length < 10,
        ),
      );
    }
  }

  Future<void> _onSortChanged(
    HomeSortChanged event,
    Emitter<HomeState> emit,
  ) async {
    final currentState = state;
    if (currentState is HomeLoaded) {
      final result = await getCatalogBooks(
        GetCatalogBooksParams(
          category: currentState.selectedCategory,
          sortBy: event.sortBy,
          searchQuery: currentState.searchQuery,
          persona: currentState.persona,
          exploreAll: currentState.exploreAll,
        ),
      );

      final books = _resolveCatalogOrFallback(
        result,
        category: currentState.selectedCategory,
        searchQuery: currentState.searchQuery,
        sortBy: event.sortBy,
        persona: currentState.persona,
        exploreAll: currentState.exploreAll,
      );

      emit(
        currentState.copyWith(
          catalogBooks: books,
          sortBy: event.sortBy,
          currentPage: 1,
          hasReachedMax: false,
        ),
      );
    }
  }

  Future<void> _onLoadMore(HomeLoadMore event, Emitter<HomeState> emit) async {
    final currentState = state;
    if (currentState is HomeLoaded && !currentState.hasReachedMax) {
      final nextPage = currentState.currentPage + 1;
      final result = await getCatalogBooks(
        GetCatalogBooksParams(
          category: currentState.selectedCategory,
          sortBy: currentState.sortBy,
          searchQuery: currentState.searchQuery,
          page: nextPage,
          persona: currentState.persona,
          exploreAll: currentState.exploreAll,
        ),
      );

      if (result.isSuccess && result.data != null) {
        final newBooks = result.data!;
        if (newBooks.isEmpty) {
          emit(currentState.copyWith(hasReachedMax: true));
        } else {
          emit(
            currentState.copyWith(
              catalogBooks: List.of(currentState.catalogBooks)
                ..addAll(newBooks),
              currentPage: nextPage,
            ),
          );
        }
      }
    }
  }

  Future<void> _onPageRequested(
    HomePageRequested event,
    Emitter<HomeState> emit,
  ) async {
    final currentState = state;
    if (currentState is HomeLoaded) {
      emit(HomeLoading());

      final result = await getCatalogBooks(
        GetCatalogBooksParams(
          category: currentState.selectedCategory,
          sortBy: currentState.sortBy,
          searchQuery: currentState.searchQuery,
          page: event.page,
          persona: currentState.persona,
          exploreAll: currentState.exploreAll,
        ),
      );

      if (result.isSuccess && result.data != null) {
        emit(
          currentState.copyWith(
            catalogBooks: result.data!,
            currentPage: event.page,
            hasReachedMax: result.data!.length < 10,
          ),
        );
      } else {
        emit(currentState);
      }
    }
  }
}

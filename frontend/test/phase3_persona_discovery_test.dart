import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:libri_flow/core/data/mock_catalog_datasource.dart';
import 'package:libri_flow/core/network/api_client.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/core/usecases/usecase.dart';
import 'package:libri_flow/core/utils/result.dart';
import 'package:libri_flow/features/book_details/domain/usecases/toggle_favorite.dart';
import 'package:libri_flow/features/home/data/repositories/remote_catalog_repository.dart';
import 'package:libri_flow/features/home/domain/entities/book.dart';
import 'package:libri_flow/features/home/domain/usecases/get_catalog_books.dart';
import 'package:libri_flow/features/home/domain/usecases/get_categories.dart';
import 'package:libri_flow/features/home/domain/usecases/get_featured_books.dart';
import 'package:libri_flow/features/home/domain/usecases/watch_favorite_ids.dart';
import 'package:libri_flow/features/home/presentation/bloc/home_bloc.dart';
import 'package:libri_flow/features/home/presentation/pages/browse_books_page.dart';
import 'package:libri_flow/features/home/presentation/pages/customer_dashboard_page.dart';
import 'package:libri_flow/features/home/presentation/pages/student_dashboard_page.dart';

class _FakeGetFeaturedBooks extends Fake implements GetFeaturedBooks {
  @override
  Future<Result<List<Book>>> call(NoParams params) async =>
      Result.success(MockCatalogDataSource.books.take(4).toList());
}

class _FakeGetCategories extends Fake implements GetCategories {
  @override
  Future<Result<List<String>>> call(NoParams params) async =>
      Result.success(MockCatalogDataSource.categories);
}

class _RecordingGetCatalogBooks extends Fake implements GetCatalogBooks {
  GetCatalogBooksParams? lastParams;

  @override
  Future<Result<List<Book>>> call(GetCatalogBooksParams params) async {
    lastParams = params;
    return Result.success(MockCatalogDataSource.books);
  }
}

class _FakeToggleFavorite extends Fake implements ToggleFavorite {}

class _FakeWatchFavoriteIds extends Fake implements WatchFavoriteIds {
  @override
  Stream<Set<String>> call(NoParams params) => Stream.value(<String>{});
}

class _StubHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _StubHttpRequest(url);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _StubHttpRequest(url);

  @override
  void close({bool force = false}) {}
}

class _StubHttpRequest extends Fake implements HttpClientRequest {
  final Uri url;
  _StubHttpRequest(this.url);

  @override
  final HttpHeaders headers = _StubHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  bool persistentConnection = true;

  @override
  int contentLength = -1;

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  Future<HttpClientResponse> close() async {
    final path = url.path;
    String body = '{}';
    if (path.endsWith('/subjects') ||
        path.endsWith('/schedule') ||
        path.endsWith('/assignments') ||
        path.endsWith('/goals')) {
      body = '[]';
    } else if (path.endsWith('/recommendations/me') ||
        path.endsWith('/recommendations')) {
      body = jsonEncode({
        'user_type': 'student',
        'count': 1,
        'recommendations': [
          {
            'id': 101,
            'title': 'Operating Systems Textbook',
            'author': 'Silberschatz',
            'category': 'Academic & Textbooks',
            'price': 350.0,
            'can_buy': true,
            'can_rent': true,
            'can_borrow': false,
            'match_reasons': ['Academic Textbook'],
          },
        ],
      });
    } else if (path.endsWith('/books')) {
      body = jsonEncode({
        'data': [
          {
            'id': 101,
            'title': 'Operating Systems Textbook',
            'author': 'Silberschatz',
            'category': 'Academic & Textbooks',
            'price': 350.0,
            'can_buy': true,
            'can_rent': true,
            'can_borrow': false,
          },
        ],
        'total': 1,
        'page': 1,
        'limit': 12,
        'has_more': false,
      });
    } else if (path.endsWith('/books/categories')) {
      body = jsonEncode([
        'All Books',
        'Academic & Textbooks',
        'Computer Science',
        'Engineering',
        'Mathematics',
        'Science',
      ]);
    }
    return _StubHttpResponse(utf8.encode(body));
  }
}

class _StubHttpHeaders extends Fake implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void forEach(void Function(String name, List<String> values) action) {}

  @override
  String? value(String name) => null;
}

class _StubHttpResponse extends Fake implements HttpClientResponse {
  final List<int> _bytes;
  _StubHttpResponse(this._bytes);

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => _bytes.length;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  String get reasonPhrase => 'OK';

  @override
  HttpHeaders get headers => _StubHttpHeaders();

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.token = null;
    ApiService.role = UserRole.none;
    ApiService.userType = UserType.customer;
    ApiService.activeExperience = UserType.customer;
  });

  test(
    'RemoteCatalogRepository sends persona and explore_all query parameters',
    () async {
      Uri? capturedUri;
      final mockHttp = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 1,
                'title': 'Operating Systems Textbook',
                'author': 'Silberschatz',
                'category': 'Computer Science',
                'price': 350.0,
                'listingType': 'forRent',
                'rating': 4.8,
                'can_buy': false,
                'can_rent': true,
                'can_borrow': false,
              },
            ],
          }),
          200,
        );
      });

      final repo = RemoteCatalogRepository(
        ApiClient(baseUrl: 'https://example.test', httpClient: mockHttp),
      );

      final res = await repo.getCatalog(persona: 'student', exploreAll: false);
      expect(res.isSuccess, isTrue);
      expect(capturedUri?.path, '/books');
      expect(capturedUri?.queryParameters['persona'], 'student');
      expect(capturedUri?.queryParameters.containsKey('explore_all'), isFalse);

      final exploreRes = await repo.getCatalog(
        persona: 'student',
        exploreAll: true,
      );
      expect(exploreRes.isSuccess, isTrue);
      expect(capturedUri?.queryParameters['explore_all'], 'true');
    },
  );

  test(
    'HomeBloc forwards persona and exploreAll through HomeStarted and category/search events',
    () async {
      final recorder = _RecordingGetCatalogBooks();
      final bloc = HomeBloc(
        getFeaturedBooks: _FakeGetFeaturedBooks(),
        getCategories: _FakeGetCategories(),
        getCatalogBooks: recorder,
        toggleFavorite: _FakeToggleFavorite(),
        watchFavoriteIds: _FakeWatchFavoriteIds(),
      );
      addTearDown(() async => bloc.close());

      bloc.add(HomeStarted(persona: 'student', exploreAll: false));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(recorder.lastParams?.persona, 'student');
      expect(recorder.lastParams?.exploreAll, isFalse);

      bloc.add(HomeCategorySelected('Computer Science'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(recorder.lastParams?.category, 'Computer Science');
      expect(recorder.lastParams?.persona, 'student');
    },
  );

  testWidgets(
    'StudentDashboardPage shows academic discovery categories and Explore All access',
    (tester) async {
      ApiService.token = 'stud_tok';
      ApiService.role = UserRole.customer;
      ApiService.userType = UserType.student;
      ApiService.activeExperience = UserType.student;

      await HttpOverrides.runZoned(() async {
        await tester.binding.setSurfaceSize(const Size(1200, 900));
        await tester.pumpWidget(
          const MaterialApp(home: StudentDashboardPage()),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          find.text('Recommended Textbooks & Study Resources'),
          findsOneWidget,
        );
        expect(find.text('All Academic'), findsOneWidget);
        expect(find.text('Academic & Textbooks'), findsWidgets);
        expect(find.text('Computer Science'), findsOneWidget);
        expect(find.text('Engineering'), findsOneWidget);
        expect(find.text('Mathematics'), findsOneWidget);
        expect(find.text('Science'), findsOneWidget);
        expect(find.text('Explore All'), findsWidgets);
        // Hardcoded fake CS501 cards must not appear
        expect(find.text('CS501 Core'), findsNothing);
      }, createHttpClient: (_) => _StubHttpClient());
    },
  );

  testWidgets(
    'CustomerDashboardPage shows general-reading categories and Buy/Rent/Borrow filters',
    (tester) async {
      ApiService.token = 'cust_tok';
      ApiService.role = UserRole.customer;
      ApiService.userType = UserType.customer;
      ApiService.activeExperience = UserType.customer;

      final bloc = HomeBloc(
        getFeaturedBooks: _FakeGetFeaturedBooks(),
        getCategories: _FakeGetCategories(),
        getCatalogBooks: _RecordingGetCatalogBooks(),
        toggleFavorite: _FakeToggleFavorite(),
        watchFavoriteIds: _FakeWatchFavoriteIds(),
      );
      addTearDown(() async => bloc.close());

      await tester.binding.setSurfaceSize(const Size(1200, 900));
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<HomeBloc>.value(
            value: bloc,
            child: const CustomerDashboardPage(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Fiction'), findsOneWidget);
      expect(find.text('Romance'), findsOneWidget);
      expect(find.text('Classic Literature'), findsOneWidget);
      expect(find.text('Computer Science'), findsOneWidget);
      expect(find.text('Buy New & Used'), findsOneWidget);
      expect(find.text('Rent Books'), findsOneWidget);
      expect(find.text('Borrow Free'), findsOneWidget);
      expect(find.text('Explore All'), findsWidgets);
    },
  );

  testWidgets(
    'BrowseBooksPage uses Student academic focus by default and switches to Explore All on tap',
    (tester) async {
      ApiService.token = 'stud_tok';
      ApiService.role = UserRole.customer;
      ApiService.userType = UserType.student;
      ApiService.activeExperience = UserType.student;

      await tester.binding.setSurfaceSize(const Size(1200, 900));
      await tester.pumpWidget(const MaterialApp(home: BrowseBooksPage()));
      await tester.pump();

      // Student default mode shows academic chips + Explore All action, hiding Romance/Fiction by default
      expect(find.text('All Academic'), findsOneWidget);
      expect(find.text('Academic & Textbooks'), findsWidgets);
      expect(find.text('Computer Science'), findsOneWidget);
      expect(find.text('Explore All'), findsOneWidget);
      expect(find.text('Romance'), findsNothing);

      // Tapping Explore All reveals full categories including Romance & Fiction while keeping Buy/Rent/Borrow
      await tester.tap(find.text('Explore All'));
      await tester.pump();

      expect(find.text('All'), findsOneWidget);
      expect(find.text('Fiction'), findsWidgets);
      expect(find.text('Romance'), findsWidgets);
      expect(find.text('Academic Focus'), findsOneWidget);
      expect(find.text('Buy'), findsOneWidget);
      expect(find.text('Rent'), findsOneWidget);
      expect(find.text('Borrow'), findsOneWidget);
    },
  );
}

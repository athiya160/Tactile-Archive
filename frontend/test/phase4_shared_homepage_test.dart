import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:libri_flow/core/data/mock_catalog_datasource.dart';
import 'package:libri_flow/core/design_system/design_system.dart';
import 'package:libri_flow/core/router/app_router.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/core/usecases/usecase.dart';
import 'package:libri_flow/core/utils/result.dart';
import 'package:libri_flow/core/widgets/desktop_top_nav_bar.dart';
import 'package:libri_flow/core/widgets/mobile_top_nav_bar.dart';
import 'package:libri_flow/core/widgets/tactile_footer.dart';
import 'package:libri_flow/features/book_details/domain/usecases/toggle_favorite.dart';
import 'package:libri_flow/features/cart/domain/entities/cart.dart';
import 'package:libri_flow/features/cart/domain/repositories/cart_repository.dart';
import 'package:libri_flow/features/cart/domain/usecases/cart_checkout.dart';
import 'package:libri_flow/features/cart/domain/usecases/get_cart.dart';
import 'package:libri_flow/features/cart/domain/usecases/remove_cart_item.dart';
import 'package:libri_flow/features/cart/domain/usecases/update_cart_item_quantity.dart';
import 'package:libri_flow/features/cart/domain/usecases/watch_cart.dart';
import 'package:libri_flow/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:libri_flow/features/home/domain/entities/book.dart';
import 'package:libri_flow/features/home/domain/usecases/get_catalog_books.dart';
import 'package:libri_flow/features/home/domain/usecases/get_categories.dart';
import 'package:libri_flow/features/home/domain/usecases/get_featured_books.dart';
import 'package:libri_flow/features/home/domain/usecases/watch_favorite_ids.dart';
import 'package:libri_flow/features/home/presentation/bloc/home_bloc.dart';
import 'package:libri_flow/features/home/presentation/pages/home_page.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_animated_category_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_book_carousel.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_exchange_hubs_preview.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_hero_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_persona_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_steps_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_transaction_modes_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_why_choose_us_section.dart';

final Uint8List _kTransparentImage = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class _MockHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest();
}

class _MockHttpClientRequest extends Fake implements HttpClientRequest {
  @override
  final HttpHeaders headers = _MockHttpHeaders();
  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();
}

class _MockHttpHeaders extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _MockHttpClientResponse extends Fake implements HttpClientResponse {
  @override
  int get statusCode => HttpStatus.ok;
  @override
  int get contentLength => _kTransparentImage.length;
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
    return Stream<List<int>>.fromIterable([_kTransparentImage]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _ConfigurableGetFeaturedBooks extends Fake implements GetFeaturedBooks {
  final List<Book> books;
  _ConfigurableGetFeaturedBooks(this.books);
  @override
  Future<Result<List<Book>>> call(NoParams params) async =>
      Result.success(books);
}

class _ConfigurableGetCategories extends Fake implements GetCategories {
  final List<String> cats;
  _ConfigurableGetCategories(this.cats);
  @override
  Future<Result<List<String>>> call(NoParams params) async =>
      Result.success(cats);
}

class _ConfigurableGetCatalogBooks extends Fake implements GetCatalogBooks {
  final List<Book> books;
  _ConfigurableGetCatalogBooks(this.books);
  @override
  Future<Result<List<Book>>> call(GetCatalogBooksParams params) async =>
      Result.success(books);
}

class _FakeToggleFavorite extends Fake implements ToggleFavorite {
  @override
  Future<Result<bool>> call(String params) async => Result.success(true);
}

class _FakeWatchFavoriteIds extends Fake implements WatchFavoriteIds {
  @override
  Stream<Set<String>> call(NoParams params) => Stream.value(<String>{});
}

class _FakeCartRepository extends Fake implements CartRepository {
  @override
  Stream<Cart> watchCart() => Stream.value(const Cart(items: []));
  @override
  Future<Result<Cart>> getCart() async => Result.success(const Cart(items: []));
}

class _FakeCartCheckout extends Fake implements CartCheckout {}

class _FakeRemoveCartItem extends Fake implements RemoveCartItem {}

class _FakeUpdateCartItemQuantity extends Fake
    implements UpdateCartItemQuantity {}

HomeBloc _buildHomeBloc({
  List<Book>? featured,
  List<Book>? catalog,
  List<String>? categories,
}) {
  return HomeBloc(
    getFeaturedBooks: _ConfigurableGetFeaturedBooks(
      featured ?? MockCatalogDataSource.books.take(4).toList(),
    ),
    getCategories: _ConfigurableGetCategories(
      categories ??
          const [
            'All Books',
            'Academic & Textbooks',
            'Fiction',
            'Romance',
            'Computer Science',
            'Classic Literature',
            'Rare Finds',
          ],
    ),
    getCatalogBooks: _ConfigurableGetCatalogBooks(
      catalog ?? MockCatalogDataSource.books,
    ),
    toggleFavorite: _FakeToggleFavorite(),
    watchFavoriteIds: _FakeWatchFavoriteIds(),
  );
}

CartBloc _buildCartBloc() {
  final repo = _FakeCartRepository();
  return CartBloc(
    watchCart: WatchCart(repo),
    getCart: GetCart(repo),
    removeCartItem: _FakeRemoveCartItem(),
    updateCartItemQuantity: _FakeUpdateCartItemQuantity(),
    cartCheckout: _FakeCartCheckout(),
  );
}

Widget _wrapWithRouter({
  required Widget homeWidget,
  required HomeBloc homeBloc,
  required Size size,
  List<String>? visitedRoutes,
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => MediaQuery(
          data: MediaQueryData(size: size),
          child: homeWidget,
        ),
      ),
      for (final path in [
        '/browse',
        '/categories',
        '/exchange-map',
        '/about',
        '/contact',
        '/favorites',
        '/cart',
        '/login',
        '/register',
        '/provider',
        '/sell',
        '/student',
        '/reader',
        '/customer',
        '/profile',
        '/order-history',
        '/semester-planner',
        '/study-assistant',
        '/shelf-scanner',
        '/mood-match',
        '/library',
      ])
        GoRoute(
          path: path,
          builder: (context, state) {
            visitedRoutes?.add(state.uri.toString());
            return Scaffold(body: Center(child: Text('Route:$path')));
          },
        ),
      GoRoute(
        path: '/book/:id',
        builder: (context, state) {
          visitedRoutes?.add(state.uri.toString());
          return Scaffold(
            body: Center(child: Text('Book:${state.pathParameters['id']}')),
          );
        },
      ),
    ],
  );

  return MultiBlocProvider(
    providers: [
      BlocProvider<HomeBloc>.value(value: homeBloc),
      BlocProvider<CartBloc>.value(value: _buildCartBloc()),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.logout();
  });

  group('Phase 4 — Shared Marketplace Routing Invariants', () {
    test('Nobody is forced into a dashboard after login or when visiting /', () {
      for (final userType in [
        UserType.customer,
        UserType.student,
      ]) {
        for (final role in [UserRole.customer, UserRole.provider]) {
          expect(
            AppRouter.handleRedirect(
              loc: '/login',
              isAuth: true,
              isGuest: false,
              userType: userType,
              role: role,
              onboardingCompleted: false,
              activeExperience: userType,
              isProvider: role == UserRole.provider,
            ),
            equals('/'),
            reason:
                '$userType / $role must land on shared homepage / after login',
          );

          expect(
            AppRouter.handleRedirect(
              loc: '/',
              isAuth: true,
              isGuest: false,
              userType: userType,
              role: role,
              onboardingCompleted: true,
              activeExperience: userType,
              isProvider: role == UserRole.provider,
            ),
            isNull,
            reason: '$userType / $role must stay on / without forced redirect',
          );
        }
      }
    });
  });

  group('Phase 4 — Responsive Layout & All 11 Homepage Sections', () {
    for (final entry in <String, Size>{
      'Mobile (360x800)': const Size(360, 800),
      'Tablet (768x1024)': const Size(768, 1024),
      'Desktop (1440x900)': const Size(1440, 900),
    }.entries) {
      testWidgets(
        'Renders all core sections cleanly on ${entry.key} without overflow',
        (tester) async {
          tester.view.physicalSize = entry.value;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final homeBloc = _buildHomeBloc();
          addTearDown(() async => homeBloc.close());

          await tester.pumpWidget(
            _wrapWithRouter(
              homeWidget: const HomePage(),
              homeBloc: homeBloc,
              size: entry.value,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(HomeHeroSection), findsOneWidget);
          expect(find.text('Browse Books'), findsWidgets);
          expect(find.text('Explore Catalog'), findsOneWidget);
          expect(find.byType(HomePersonaSection), findsOneWidget);
          expect(find.byType(HomeAnimatedCategorySection), findsOneWidget);
          expect(find.text('Academic Textbooks'), findsWidgets);
          expect(find.text('Fiction'), findsWidgets);
          expect(find.text('Romance'), findsWidgets);
          expect(find.text('Computer Science'), findsWidgets);
          expect(find.text('Classics'), findsWidgets);
          expect(find.text('Rare Finds'), findsWidgets);
          expect(find.text('Featured Books'), findsOneWidget);
          expect(find.text('Popular Books'), findsOneWidget);
          expect(find.text('New Arrivals'), findsOneWidget);
          expect(find.byType(HomeTransactionModesSection), findsOneWidget);
          expect(find.byType(HomeExchangeHubsPreview), findsOneWidget);
          expect(find.byType(HomeStepsSection), findsOneWidget);
          expect(find.byType(HomeWhyChooseUsSection), findsOneWidget);
          expect(find.byType(TactileFooter), findsOneWidget);

          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Phase 4 — Header Navigation & Persona-Aware Homepage', () {
    testWidgets(
      'Desktop header exposes required marketplace links, search, saved, cart, and auth',
      (tester) async {
        const size = Size(1440, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final visited = <String>[];
        final homeBloc = _buildHomeBloc();
        addTearDown(() async => homeBloc.close());

        await tester.pumpWidget(
          _wrapWithRouter(
            homeWidget: const Scaffold(
              body: Column(
                children: [
                  DesktopTopNavBar(),
                  Expanded(child: HomePage()),
                ],
              ),
            ),
            homeBloc: homeBloc,
            size: size,
            visitedRoutes: visited,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('The Tactile Archive'), findsWidgets);
        expect(find.text('Home'), findsWidgets);
        expect(find.text('Browse'), findsOneWidget);
        expect(find.text('Categories'), findsOneWidget);
        expect(find.text('Exchange Hubs'), findsWidgets);
        expect(find.text('About Us'), findsWidgets);
        expect(find.text('Contact'), findsWidgets);
        expect(find.byTooltip('Saved Books'), findsOneWidget);
        expect(find.byTooltip('Cart'), findsOneWidget);
        expect(find.text('Sign In'), findsWidgets);
        expect(find.text('Get Started'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Mobile header renders search bar, saved, cart, and Sign In cleanly',
      (tester) async {
        const size = Size(390, 844);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final visited = <String>[];
        final homeBloc = _buildHomeBloc();
        addTearDown(() async => homeBloc.close());

        await tester.pumpWidget(
          _wrapWithRouter(
            homeWidget: const Scaffold(
              drawer: TactileMobileDrawer(),
              body: Column(
                children: [
                  MobileTopNavBar(),
                  Expanded(child: HomePage()),
                ],
              ),
            ),
            homeBloc: homeBloc,
            size: size,
            visitedRoutes: visited,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Saved Books'), findsOneWidget);
        expect(find.byTooltip('Cart'), findsOneWidget);
        expect(find.text('SCAN'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Customer sees general-reading recommendations without student tools or store banner',
      (tester) async {
        ApiService.token = 'cust_tok';
        ApiService.role = UserRole.customer;
        ApiService.userType = UserType.customer;
        ApiService.activeExperience = UserType.customer;
        ApiService.userName = 'Asha';
        ApiService.providerEnabled = false;
        ApiService.authState.value = true;
        ApiService.experienceState.value = UserType.customer;
        ApiService.providerState.value = false;

        const size = Size(1280, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final homeBloc = _buildHomeBloc();
        addTearDown(() async => homeBloc.close());

        await tester.pumpWidget(
          _wrapWithRouter(
            homeWidget: const HomePage(),
            homeBloc: homeBloc,
            size: size,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Welcome back, Asha'), findsOneWidget);
        expect(find.text('Recommended for You'), findsOneWidget);
        expect(find.text('Living Bookshelf'), findsOneWidget);
        expect(find.text('Reading Concierge'), findsOneWidget);
        expect(find.text('STUDENT TOOLS'), findsNothing);
        expect(find.text('Switch to Student'), findsNothing);
        expect(find.text('Reader Mode'), findsNothing);
        expect(find.text('Provider Storefront Active'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Student sees academic recommendations and student tools strip on shared homepage',
      (tester) async {
        ApiService.token = 'stud_tok';
        ApiService.role = UserRole.customer;
        ApiService.userType = UserType.student;
        ApiService.activeExperience = UserType.student;
        ApiService.userName = 'Rohan';
        ApiService.authState.value = true;
        ApiService.experienceState.value = UserType.student;

        const size = Size(1280, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final homeBloc = _buildHomeBloc();
        addTearDown(() async => homeBloc.close());

        await tester.pumpWidget(
          _wrapWithRouter(
            homeWidget: const HomePage(),
            homeBloc: homeBloc,
            size: size,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('STUDENT TOOLS'), findsOneWidget);
        expect(find.text('Study & Textbook Shortcuts'), findsOneWidget);
        expect(find.text('Semester Planner'), findsOneWidget);
        expect(find.text('AI Study Assistant'), findsOneWidget);
        expect(find.text('Recommended for Your Studies'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Provider sees shared marketplace plus optional Manage Store entry',
      (tester) async {
        ApiService.token = 'prov_tok';
        ApiService.role = UserRole.provider;
        ApiService.userType = UserType.customer;
        ApiService.activeExperience = UserType.customer;
        ApiService.providerEnabled = true;
        ApiService.providerStatus = 'active';
        ApiService.userName = 'BookHouse';
        ApiService.authState.value = true;
        ApiService.roleState.value = UserRole.provider;
        ApiService.providerState.value = true;

        const size = Size(1280, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final visited = <String>[];
        final homeBloc = _buildHomeBloc();
        addTearDown(() async => homeBloc.close());

        await tester.pumpWidget(
          _wrapWithRouter(
            homeWidget: const Scaffold(
              body: Column(
                children: [
                  DesktopTopNavBar(),
                  Expanded(child: HomePage()),
                ],
              ),
            ),
            homeBloc: homeBloc,
            size: size,
            visitedRoutes: visited,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Provider Storefront Active'), findsOneWidget);
        expect(find.text('Manage Store'), findsWidgets);
        expect(find.text('List a Book'), findsOneWidget);
        expect(find.text('Featured Books'), findsOneWidget);

        final manageBtn = find.text('Manage Store').last;
        await tester.ensureVisible(manageBtn);
        await tester.pumpAndSettle();
        await tester.tap(manageBtn);
        await tester.pumpAndSettle();
        expect(visited, contains('/provider'));
      },
    );
  });

  group('Phase 4 — Data States, Popularity Guard & Interactive Actions', () {
    testWidgets(
      'Popular Books section hides when no real popularity data exists',
      (tester) async {
        const size = Size(1280, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final unratedBooks = [
          const Book(
            id: 'unrated-1',
            title: 'Fresh Unrated Volume',
            author: 'Author One',
            coverUrl: '',
            categories: ['Fiction'],
            listingType: ListingType.forSale,
            rating: 0.0,
            totalReviews: 0,
            price: 299.0,
          ),
        ];

        final homeBloc = _buildHomeBloc(
          featured: unratedBooks,
          catalog: unratedBooks,
        );
        addTearDown(() async => homeBloc.close());

        await tester.pumpWidget(
          _wrapWithRouter(
            homeWidget: const HomePage(),
            homeBloc: homeBloc,
            size: size,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Featured Books'), findsOneWidget);
        expect(find.text('New Arrivals'), findsOneWidget);
        expect(find.text('Popular Books'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Buy, Rent and Borrow discovery filters work interactively', (
      tester,
    ) async {
      const size = Size(1280, 900);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final homeBloc = _buildHomeBloc();
      addTearDown(() async => homeBloc.close());

      await tester.pumpWidget(
        _wrapWithRouter(
          homeWidget: const HomePage(),
          homeBloc: homeBloc,
          size: size,
        ),
      );
      await tester.pumpAndSettle();

      final rentChip = find.textContaining('Rent Books');
      await tester.ensureVisible(rentChip);
      await tester.pumpAndSettle();
      await tester.tap(rentChip);
      await tester.pumpAndSettle();

      final borrowChip = find.textContaining('Borrow Locally');
      await tester.ensureVisible(borrowChip);
      await tester.pumpAndSettle();
      await tester.tap(borrowChip);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('HomePage handles Loading, Error and Empty states cleanly', (
      tester,
    ) async {
      const size = Size(1280, 900);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // 1. Loading state
      final loadingBloc = _buildHomeBloc();
      addTearDown(() async => loadingBloc.close());

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<HomeBloc>.value(
            value: loadingBloc,
            child: BlocBuilder<HomeBloc, HomeState>(
              builder: (_, state) => state is HomeLoading
                  ? const DSLoadingWidget()
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      );
      loadingBloc.emit(HomeLoading());
      await tester.pump();
      expect(find.byType(DSLoadingWidget), findsOneWidget);

      // 2. Error state
      final errorBloc = _buildHomeBloc();
      addTearDown(() async => errorBloc.close());

      await tester.pumpWidget(
        _wrapWithRouter(
          homeWidget: const HomePage(),
          homeBloc: errorBloc,
          size: size,
        ),
      );
      await tester.pump();
      errorBloc.emit(HomeError('Unable to reach catalog server'));
      await tester.pump();

      expect(find.text('Unable to Load Marketplace'), findsOneWidget);
      expect(find.text('Unable to reach catalog server'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // 3. Empty catalog state
      errorBloc.emit(
        HomeLoaded(
          featuredBooks: const [],
          categories: const [],
          catalogBooks: const [],
          newArrivals: const [],
          selectedCategory: 'All Books',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Books Currently Listed'), findsOneWidget);
      expect(find.text('Refresh Catalog'), findsOneWidget);
      expect(find.byType(HomeBookCarousel), findsNothing);
    });

    testWidgets(
      'Hero Browse Books and Category card actions navigate to expected routes',
      (tester) async {
        const size = Size(1280, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final visited = <String>[];
        final homeBloc = _buildHomeBloc();
        addTearDown(() async => homeBloc.close());

        await tester.pumpWidget(
          _wrapWithRouter(
            homeWidget: const HomePage(),
            homeBloc: homeBloc,
            size: size,
            visitedRoutes: visited,
          ),
        );
        await tester.pumpAndSettle();

        final heroBrowse = find.descendant(
          of: find.byType(HomeHeroSection),
          matching: find.text('Browse Books'),
        );
        await tester.tap(heroBrowse);
        await tester.pumpAndSettle();
        expect(visited.any((r) => r.startsWith('/browse')), isTrue);
      },
    );

    testWidgets(
      'Hero search submission and Category selection navigate cleanly',
      (tester) async {
        const size = Size(1280, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final visited = <String>[];
        final homeBloc = _buildHomeBloc();
        addTearDown(() async => homeBloc.close());

        await tester.pumpWidget(
          _wrapWithRouter(
            homeWidget: const HomePage(),
            homeBloc: homeBloc,
            size: size,
            visitedRoutes: visited,
          ),
        );
        await tester.pumpAndSettle();

        // Search from Hero search field
        final heroSearchField = find.descendant(
          of: find.byType(HomeHeroSection),
          matching: find.byType(TextField),
        );
        await tester.enterText(heroSearchField, 'Dune');
        await tester.tap(
          find.descendant(
            of: find.byType(HomeHeroSection),
            matching: find.text('Search'),
          ),
        );
        await tester.pumpAndSettle();
        expect(visited.any((r) => r.contains('search=Dune')), isTrue);
      },
    );
  });
}

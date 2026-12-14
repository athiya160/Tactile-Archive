import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:libri_flow/core/config/app_config.dart';
import 'package:libri_flow/core/data/mock_catalog_datasource.dart';
import 'package:libri_flow/core/di/service_locator.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/core/usecases/usecase.dart';
import 'package:libri_flow/core/utils/result.dart';
import 'package:libri_flow/core/widgets/desktop_top_nav_bar.dart';
import 'package:libri_flow/core/widgets/mobile_top_nav_bar.dart';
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
import 'package:libri_flow/features/home/presentation/widgets/home_benefits_bar.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_hero_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_persona_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_roles_entry_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_transaction_modes_section.dart';

final Uint8List _kTransparentPng = Uint8List.fromList(<int>[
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
  int get contentLength => _kTransparentPng.length;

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
    return Stream<List<int>>.fromIterable([_kTransparentPng]).listen(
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

class _StubGetFeaturedBooks extends Fake implements GetFeaturedBooks {
  final List<Book> books;
  _StubGetFeaturedBooks(this.books);
  @override
  Future<Result<List<Book>>> call(NoParams params) async =>
      Result.success(books);
}

class _StubGetCategories extends Fake implements GetCategories {
  @override
  Future<Result<List<String>>> call(NoParams params) async =>
      Result.success(const [
        'All Books',
        'Academic Textbooks',
        'Fiction',
        'Romance',
        'Computer Science',
        'Classics',
        'Rare Finds',
      ]);
}

class _StubGetCatalogBooks extends Fake implements GetCatalogBooks {
  final List<Book> books;
  _StubGetCatalogBooks(this.books);
  @override
  Future<Result<List<Book>>> call(GetCatalogBooksParams params) async =>
      Result.success(books);
}

class _StubToggleFavorite extends Fake implements ToggleFavorite {
  @override
  Future<Result<bool>> call(String params) async => Result.success(true);
}

class _StubWatchFavoriteIds extends Fake implements WatchFavoriteIds {
  @override
  Stream<Set<String>> call(NoParams params) => Stream.value(<String>{});
}

class _StubCartRepository extends Fake implements CartRepository {
  @override
  Stream<Cart> watchCart() => Stream.value(const Cart(items: []));
  @override
  Future<Result<Cart>> getCart() async => Result.success(const Cart(items: []));
}

class _StubCartCheckout extends Fake implements CartCheckout {}

class _StubRemoveCartItem extends Fake implements RemoveCartItem {}

class _StubUpdateCartItemQuantity extends Fake
    implements UpdateCartItemQuantity {}

HomeBloc _createHomeBloc() {
  return HomeBloc(
    getFeaturedBooks: _StubGetFeaturedBooks(
      MockCatalogDataSource.books.take(4).toList(),
    ),
    getCategories: _StubGetCategories(),
    getCatalogBooks: _StubGetCatalogBooks(MockCatalogDataSource.books),
    toggleFavorite: _StubToggleFavorite(),
    watchFavoriteIds: _StubWatchFavoriteIds(),
  );
}

CartBloc _createCartBloc() {
  final repo = _StubCartRepository();
  return CartBloc(
    watchCart: WatchCart(repo),
    getCart: GetCart(repo),
    removeCartItem: _StubRemoveCartItem(),
    updateCartItemQuantity: _StubUpdateCartItemQuantity(),
    cartCheckout: _StubCartCheckout(),
  );
}

Widget _wrapHomePage({
  required Size size,
  required HomeBloc homeBloc,
  bool disableAnimations = false,
}) {
  final isDesktop = size.width >= 900;
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          appBar: isDesktop
              ? const PreferredSize(
                  preferredSize: Size.fromHeight(64),
                  child: DesktopTopNavBar(),
                )
              : const MobileTopNavBar(),
          drawer: isDesktop ? null : const TactileMobileDrawer(),
          body: const HomePage(),
        ),
      ),
      for (final p in [
        '/browse',
        '/categories',
        '/exchange-map',
        '/provider',
        '/sell',
        '/login',
        '/register',
        '/welcome',
      ])
        GoRoute(
          path: p,
          builder: (context, state) =>
              Scaffold(body: Center(child: Text('ROUTE:$p'))),
        ),
    ],
  );

  return MediaQuery(
    data: MediaQueryData(size: size, disableAnimations: disableAnimations),
    child: MultiBlocProvider(
      providers: [
        BlocProvider<HomeBloc>.value(value: homeBloc),
        BlocProvider<CartBloc>.value(value: _createCartBloc()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    HttpOverrides.global = _TestHttpOverrides();
    ApiService.baseUrl = 'http://127.0.0.1:1';
    await sl.reset();
    await initServiceLocator(
      const AppEnvironment(
        name: 'test',
        apiUrl: 'http://127.0.0.1:1',
        useMock: true,
      ),
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.logout();
  });

  group('Redesigned Homepage Sections', () {
    testWidgets(
      'HomeHeroSection renders split editorial artwork, floating cards, and reduced-motion cleanly',
      (tester) async {
        const size = Size(1440, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(size: size, disableAnimations: true),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: HomeHeroSection(
                    onExplorePressed: () {},
                    onExploreCatalogPressed: () {},
                    onSellPressed: () {},
                    showcaseBooks: MockCatalogDataSource.books.take(3).toList(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ONE WORLD · THREE WAYS TO READ'), findsOneWidget);
        expect(
          find.text('Discover, Borrow & Share\nBooks Around You'),
          findsOneWidget,
        );
        expect(find.byType(HeroEditorialImage), findsOneWidget);
        expect(find.text('Discover your next read'), findsOneWidget);
        expect(find.text('FEATURED ARCHIVE SHELF'), findsOneWidget);
        expect(find.text('Rent, borrow or buy'), findsOneWidget);
        expect(find.text('Connect with local book lovers'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
        expect(find.text('Explore Catalog'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('HomeBenefitsBar displays all 4 editorial trust items', (
      tester,
    ) async {
      const size = Size(1280, 600);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: HomeBenefitsBar())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Curated Print Catalog'), findsOneWidget);
      expect(find.text('Escrow Protected'), findsOneWidget);
      expect(find.text('Verified Exchange Hubs'), findsOneWidget);
      expect(find.text('Flexible Returns'), findsOneWidget);
      expect(find.text('Verified print editions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'HomeAnimatedCategorySection renders horizontal rail on mobile and grid on desktop',
      (tester) async {
        // Mobile horizontal scroll rail
        const mobile = Size(390, 844);
        tester.view.physicalSize = mobile;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(size: mobile),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: HomeAnimatedCategorySection(
                    onCategorySelected: (_) {},
                    catalogBooks: MockCatalogDataSource.books,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is ListView && w.scrollDirection == Axis.horizontal,
          ),
          findsOneWidget,
        );
        expect(find.text('Academic Textbooks'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Desktop grid
        const desktop = Size(1440, 900);
        tester.view.physicalSize = desktop;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(size: desktop),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: HomeAnimatedCategorySection(
                    onCategorySelected: (_) {},
                    catalogBooks: MockCatalogDataSource.books,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fiction'), findsOneWidget);
        expect(find.text('Rare Finds'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'HomeTransactionModesSection shows Buy, Rent, Borrow cards and filters real books',
      (tester) async {
        const size = Size(1440, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final bloc = _createHomeBloc()..add(HomeStarted());
        addTearDown(bloc.close);

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(size: size),
              child: BlocProvider<HomeBloc>.value(
                value: bloc,
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: HomeTransactionModesSection(
                      books: MockCatalogDataSource.books,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Buy Editions'), findsOneWidget);
        expect(find.text('Rent Textbooks'), findsOneWidget);
        expect(find.text('Community Borrow'), findsOneWidget);
        expect(find.textContaining('Borrow Locally'), findsOneWidget);
        expect(find.text('Browse Purchases'), findsOneWidget);

        await tester.tap(find.textContaining('Rent Books'));
        await tester.pumpAndSettle();
        expect(find.text('Browse Rentals'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Responsive Multi-Device Sweep & Role Preservation', () {
    for (final entry in <String, Size>{
      'Mobile Small (360x800)': const Size(360, 800),
      'Mobile Standard (390x844)': const Size(390, 844),
      'Tablet (768x1024)': const Size(768, 1024),
      'Desktop (1440x900)': const Size(1440, 900),
      'Wide Desktop (1920x1080)': const Size(1920, 1080),
    }.entries) {
      testWidgets(
        'Full redesigned HomePage renders cleanly without overflow on ${entry.key}',
        (tester) async {
          tester.view.physicalSize = entry.value;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final bloc = _createHomeBloc();
          addTearDown(bloc.close);

          await tester.pumpWidget(
            _wrapHomePage(size: entry.value, homeBloc: bloc),
          );
          await tester.pumpAndSettle();

          expect(find.byType(HomeHeroSection), findsOneWidget);
          expect(find.byType(HomeBenefitsBar), findsOneWidget);
          expect(find.byType(HomePersonaSection), findsOneWidget);
          expect(find.byType(HomeRolesEntrySection), findsOneWidget);
          expect(find.byType(HomeAnimatedCategorySection), findsOneWidget);
          expect(find.byType(HomeTransactionModesSection), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'Customer does not see Student switcher; approved Provider sees Manage Store on /',
      (tester) async {
        const size = Size(1440, 900);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // Customer session
        SharedPreferences.setMockInitialValues({
          'auth_token': 'customer_jwt',
          'user_role': 'customer',
          'user_type': 'customer',
          'active_experience': 'customer',
          'user_name': 'Amina Customer',
          'onboarding_completed': true,
        });
        await ApiService.loadToken();

        final customerBloc = _createHomeBloc();
        addTearDown(customerBloc.close);
        await tester.pumpWidget(
          _wrapHomePage(size: size, homeBloc: customerBloc),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeHeroSection), findsOneWidget);
        expect(find.text('Switch to Student Mode'), findsNothing);
        expect(find.text('Student Mode'), findsNothing);
        expect(find.text('Manage Store'), findsNothing);
        expect(tester.takeException(), isNull);

        // Approved provider session
        SharedPreferences.setMockInitialValues({
          'auth_token': 'provider_jwt',
          'user_role': 'provider',
          'user_type': 'customer',
          'active_experience': 'customer',
          'provider_enabled': true,
          'provider_status': 'approved',
          'user_name': 'Approved Store',
          'onboarding_completed': true,
        });
        await ApiService.loadToken();

        final providerBloc = _createHomeBloc();
        addTearDown(providerBloc.close);
        await tester.pumpWidget(
          _wrapHomePage(size: size, homeBloc: providerBloc),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeHeroSection), findsOneWidget);
        expect(find.text('Manage Store'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

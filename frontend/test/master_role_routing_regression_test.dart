import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:libri_flow/core/data/mock_catalog_datasource.dart';
import 'package:libri_flow/core/di/service_locator.dart';
import 'package:libri_flow/core/config/app_config.dart';
import 'package:libri_flow/core/router/app_router.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/core/services/google_auth_service.dart';
import 'package:libri_flow/core/usecases/usecase.dart';
import 'package:libri_flow/core/utils/result.dart';
import 'package:libri_flow/core/widgets/desktop_top_nav_bar.dart';
import 'package:libri_flow/core/widgets/mobile_top_nav_bar.dart';
import 'package:libri_flow/features/account_settings/presentation/bloc/settings_bloc.dart';
import 'package:libri_flow/features/account_settings/presentation/pages/account_settings_page.dart';
import 'package:libri_flow/features/auth/presentation/pages/auth_landing_page.dart';
import 'package:libri_flow/features/auth/presentation/pages/register_page.dart';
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
import 'package:libri_flow/features/home/presentation/widgets/home_persona_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_roles_entry_section.dart';
import 'package:libri_flow/features/profile/presentation/pages/profile_page.dart';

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
    return Stream<List<int>>.fromIterable([
      _kTransparentImage,
    ]).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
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
  Future<Result<List<Book>>> call(NoParams params) async => Result.success(books);
}

class _ConfigurableGetCategories extends Fake implements GetCategories {
  final List<String> cats;
  _ConfigurableGetCategories(this.cats);
  @override
  Future<Result<List<String>>> call(NoParams params) async => Result.success(cats);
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

class _FakeUpdateCartItemQuantity extends Fake implements UpdateCartItemQuantity {}

HomeBloc _buildHomeBloc() {
  return HomeBloc(
    getFeaturedBooks: _ConfigurableGetFeaturedBooks(
      MockCatalogDataSource.books.take(4).toList(),
    ),
    getCategories: _ConfigurableGetCategories(const [
      'All Books',
      'Academic & Textbooks',
      'Fiction',
      'Romance',
      'Computer Science',
      'Classic Literature',
      'Rare Finds',
    ]),
    getCatalogBooks: _ConfigurableGetCatalogBooks(MockCatalogDataSource.books),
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

Widget _wrapHomeHost({
  required Size size,
  required HomeBloc homeBloc,
  bool isDesktop = true,
  List<String>? visitedRoutes,
}) {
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
        '/library',
        '/favorites',
        '/order-history',
        '/ai-concierge',
        '/profile',
        '/account-settings',
        '/provider',
        '/sell',
        '/student',
        '/semester-planner',
        '/study-assistant',
        '/login',
        '/register',
        '/welcome',
      ])
        GoRoute(
          path: p,
          builder: (context, state) {
            visitedRoutes?.add(state.uri.toString());
            return Scaffold(body: Center(child: Text('ROUTE:$p')));
          },
        ),
    ],
  );

  return MediaQuery(
    data: MediaQueryData(size: size),
    child: MultiBlocProvider(
      providers: [
        BlocProvider<HomeBloc>.value(value: homeBloc),
        BlocProvider<CartBloc>.value(value: _buildCartBloc()),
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

  group('Section 9A — Strictly 3 Login / Registration Account Types', () {
    test('UserType enum exposes only customer and student; reader maps to customer', () {
      expect(UserType.values, equals([UserType.customer, UserType.student]));
      expect(ApiService.parseUserType('customer'), equals(UserType.customer));
      expect(ApiService.parseUserType('reader'), equals(UserType.customer));
      expect(ApiService.parseUserType('provider'), equals(UserType.customer));
      expect(ApiService.parseUserType('lender'), equals(UserType.customer));
      expect(ApiService.parseUserType('student'), equals(UserType.student));
    });

    test('Legacy reader session in SharedPreferences normalizes safely to customer', () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'legacy_reader_jwt',
        'user_role': 'customer',
        'user_persona': 'reader',
        'user_type': 'reader',
        'active_experience': 'reader',
        'user_name': 'Legacy Reader User',
        'onboarding_completed': true,
      });

      await ApiService.loadToken();

      expect(ApiService.isLoggedIn, isTrue);
      expect(ApiService.userType, equals(UserType.customer));
      expect(ApiService.activeExperience, equals(UserType.customer));
      expect(ApiService.isCustomer, isTrue);
      expect(ApiService.isStudent, isFalse);
      expect(ApiService.isProvider, isFalse);
    });

    testWidgets('AuthLandingPage & RegisterPage expose only Customer, Student, Provider (no Reader)', (
      tester,
    ) async {
      const size = Size(1280, 900);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: size),
            child: const AuthLandingPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("I'm a Customer"), findsOneWidget);
      expect(find.text("I'm a Student"), findsOneWidget);
      expect(find.text("I'm a Provider"), findsOneWidget);
      expect(find.text("I'm a Reader"), findsNothing);
      expect(find.text('Lender Mode'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: size),
            child: const Scaffold(body: RegisterPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("I'm a Customer"), findsOneWidget);
      expect(find.text("I'm a Student"), findsOneWidget);
      expect(find.text("I'm a Provider"), findsOneWidget);
      expect(find.text("I'm a Reader"), findsNothing);
      expect(find.text('Continue to Lender Signup'), findsNothing);
    });
  });

  group('Section 9B — Customer Homepage & Reader Features Included (No Student/Reader Switcher)', () {
    testWidgets('Customer lands on /, sees Reader features, and sees NO Student or Reader switcher', (
      tester,
    ) async {
      const size = Size(1280, 900);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({
        'auth_token': 'customer_jwt',
        'user_role': 'customer',
        'user_type': 'customer',
        'active_experience': 'customer',
        'user_name': 'Neha Customer',
        'provider_enabled': false,
        'provider_status': 'not_enrolled',
        'onboarding_completed': true,
      });
      await ApiService.loadToken();

      final homeBloc = _buildHomeBloc();
      addTearDown(() async => homeBloc.close());

      await tester.pumpWidget(_wrapHomeHost(size: size, homeBloc: homeBloc));
      await tester.pumpAndSettle();

      // Reader capabilities live inside Customer
      expect(find.text('Welcome back, Neha Customer'), findsOneWidget);
      expect(find.text('Living Bookshelf'), findsOneWidget);
      expect(find.text('Reading Concierge'), findsOneWidget);
      expect(find.text('Saved Books'), findsWidgets);
      expect(find.text('My Orders'), findsOneWidget);

      // No Student or Reader switchers / Academic UI on Customer homepage
      expect(find.text('STUDENT TOOLS'), findsNothing);
      expect(find.text('Semester Planner'), findsNothing);
      expect(find.text('AI Study Assistant'), findsNothing);
      expect(find.text('Switch to Student'), findsNothing);
      expect(find.text('Student Mode'), findsNothing);
      expect(find.text('Reader Mode'), findsNothing);
      expect(find.byType(HomeRolesEntrySection), findsNothing);
      expect(find.byType(HomePersonaSection), findsOneWidget);
      expect(find.text('Manage Store'), findsNothing);

      // Account menu also has Living Bookshelf and NO switchers
      await tester.tap(find.byKey(const ValueKey('desktop_account_menu_button')));
      await tester.pumpAndSettle();
      expect(find.text('Living Bookshelf'), findsWidgets);
      expect(find.text('Switch to Student'), findsNothing);
      expect(find.text('Switch to Reader'), findsNothing);
      expect(find.text('Switch to Customer'), findsNothing);
      expect(find.text('Manage Store'), findsNothing);
    });

    test('Customer cannot switch into Student or escalate via stale activeExperience', () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'customer_jwt',
        'user_role': 'customer',
        'user_type': 'customer',
        'active_experience': 'student', // Stale or spoofed state!
        'onboarding_completed': false,
      });
      await ApiService.loadToken();

      // Stale student experience must be ignored for Customer account
      expect(ApiService.userType, equals(UserType.customer));
      expect(ApiService.activeExperience, equals(UserType.customer));
      expect(ApiService.isStudent, isFalse);

      final switched = await ApiService.switchExperience(UserType.student);
      expect(switched, isFalse);
      expect(ApiService.userType, equals(UserType.customer));

      // Customer blocked from Student-only routes even if activeExperience param passed as student
      for (final studentRoute in ['/student', '/semester-planner', '/study-assistant']) {
        expect(
          AppRouter.handleRedirect(
            loc: studentRoute,
            isAuth: true,
            isGuest: false,
            userType: UserType.customer,
            activeExperience: UserType.student,
            role: UserRole.customer,
            onboardingCompleted: true,
          ),
          equals('/'),
        );
      }
    });
  });

  group('Section 9C — Student Shared Homepage & Explore All Access', () {
    testWidgets('Student lands on /, sees academic tools + Explore All, no Customer/Reader switcher', (
      tester,
    ) async {
      const size = Size(1280, 900);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({
        'auth_token': 'student_jwt',
        'user_role': 'customer',
        'user_type': 'student',
        'active_experience': 'student',
        'user_name': 'Kabir Student',
        'onboarding_completed': false,
      });
      await ApiService.loadToken();

      // Login must land on /, NEVER auto-redirect to /student
      expect(
        AppRouter.handleRedirect(
          loc: '/login',
          isAuth: true,
          isGuest: false,
          userType: ApiService.userType,
          activeExperience: ApiService.activeExperience,
          role: ApiService.role,
          onboardingCompleted: false,
        ),
        equals('/'),
      );
      expect(
        AppRouter.handleRedirect(
          loc: '/',
          isAuth: true,
          isGuest: false,
          userType: ApiService.userType,
          activeExperience: ApiService.activeExperience,
          role: ApiService.role,
          onboardingCompleted: false,
        ),
        isNull,
      );

      final homeBloc = _buildHomeBloc();
      addTearDown(() async => homeBloc.close());
      await tester.pumpWidget(_wrapHomeHost(size: size, homeBloc: homeBloc));
      await tester.pumpAndSettle();

      expect(find.text('STUDENT TOOLS'), findsOneWidget);
      expect(find.text('Semester Planner'), findsOneWidget);
      expect(find.text('AI Study Assistant'), findsOneWidget);
      expect(find.text('Recommended for Your Studies'), findsOneWidget);
      expect(find.text('Explore All'), findsOneWidget);
      expect(find.text('Reader Mode'), findsNothing);
    });
  });

  group('Section 9D & 9E — Provider Landing, Manage Store Approval Gating & Auth Lifecycle', () {
    test('Approved Provider, Pending/Rejected/Suspended Provider, Email/Google/Refresh/Logout routing', () async {
      // 1. Approved + enabled Provider (even with legacy role=provider or activeExperience != customer)
      SharedPreferences.setMockInitialValues({
        'auth_token': 'approved_prov_jwt',
        'user_role': 'provider',
        'user_type': 'customer',
        'active_experience': 'provider',
        'provider_enabled': true,
        'provider_status': 'active',
        'onboarding_completed': true,
      });
      await ApiService.loadToken();

      expect(ApiService.isProvider, isTrue);
      expect(ApiService.userType, equals(UserType.customer));
      expect(ApiService.activeExperience, equals(UserType.customer));

      // Login / Google post-auth / Home ALL resolve to '/' — NEVER '/provider' or '/lender'
      expect(GoogleAuthService.resolvePostAuthRoute(), equals('/'));
      expect(
        AppRouter.handleRedirect(
          loc: '/login',
          isAuth: true,
          isGuest: false,
          userType: ApiService.userType,
          activeExperience: ApiService.activeExperience,
          role: ApiService.role,
          isProvider: ApiService.isProvider,
          onboardingCompleted: true,
        ),
        equals('/'),
      );
      expect(
        AppRouter.handleRedirect(
          loc: '/',
          isAuth: true,
          isGuest: false,
          userType: ApiService.userType,
          activeExperience: ApiService.activeExperience,
          role: ApiService.role,
          isProvider: ApiService.isProvider,
          onboardingCompleted: true,
        ),
        isNull,
      );

      // Deliberate /provider works only for approved+enabled Provider
      expect(
        AppRouter.handleRedirect(
          loc: '/provider',
          isAuth: true,
          isGuest: false,
          userType: ApiService.userType,
          role: ApiService.role,
          isProvider: ApiService.isProvider,
          onboardingCompleted: true,
        ),
        isNull,
      );

      // 2. Pending / Rejected / Suspended / Disabled providers do NOT count as active Provider
      for (final badStatus in ['pending_approval', 'rejected', 'suspended']) {
        SharedPreferences.setMockInitialValues({
          'auth_token': 'unapproved_prov_jwt',
          'user_role': 'provider', // Even if legacy role says provider!
          'user_type': 'customer',
          'provider_enabled': true,
          'provider_status': badStatus,
          'onboarding_completed': true,
        });
        await ApiService.loadToken();
        expect(
          ApiService.isProvider,
          isFalse,
          reason: 'Provider status $badStatus must not unlock Manage Store',
        );
        expect(
          AppRouter.handleRedirect(
            loc: '/provider',
            isAuth: true,
            isGuest: false,
            userType: ApiService.userType,
            role: ApiService.role,
            isProvider: ApiService.isProvider,
            onboardingCompleted: true,
          ),
          equals('/'),
        );
        expect(
          AppRouter.handleRedirect(
            loc: '/lender',
            isAuth: true,
            isGuest: false,
            userType: ApiService.userType,
            role: ApiService.role,
            isProvider: ApiService.isProvider,
            onboardingCompleted: true,
          ),
          equals('/'),
        );
      }

      // 3. Logout & re-login clears stale state cleanly
      await ApiService.logout();
      expect(ApiService.isLoggedIn, isFalse);
      expect(ApiService.isProvider, isFalse);
      expect(ApiService.userType, equals(UserType.customer));
      expect(ApiService.role, equals(UserRole.none));
    });
  });

  group('Section 9F — Desktop & Mobile Drawer, Profile & Settings Verification', () {
    testWidgets('Mobile Drawer exposes Reading features to Customer and Manage Store only to Approved Provider', (
      tester,
    ) async {
      const mobileSize = Size(390, 844);
      tester.view.physicalSize = mobileSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Pending provider Customer should NOT see Manage Store or Reader Mode or Lender Hub
      SharedPreferences.setMockInitialValues({
        'auth_token': 'pending_jwt',
        'user_role': 'customer',
        'user_type': 'customer',
        'provider_enabled': true,
        'provider_status': 'pending_approval',
        'user_name': 'Pending Store',
      });
      await ApiService.loadToken();

      final homeBloc = _buildHomeBloc();
      addTearDown(() async => homeBloc.close());

      await tester.pumpWidget(
        _wrapHomeHost(size: mobileSize, homeBloc: homeBloc, isDesktop: false),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Archive Menu'));
      await tester.pumpAndSettle();

      expect(find.text('Living Bookshelf'), findsWidgets);
      expect(find.text('Manage Store'), findsNothing);
      expect(find.text('Lender & Provider Hub'), findsNothing);
      expect(find.text('📖 Reader Mode'), findsNothing);
      expect(find.text('Adaptive Experience Quick-Switch Bar'), findsNothing);
      expect(tester.takeException(), isNull);

      // Approved + enabled Provider sees Manage Store inside drawer & on homepage without redirect
      SharedPreferences.setMockInitialValues({
        'auth_token': 'active_prov_jwt',
        'user_role': 'provider',
        'user_type': 'customer',
        'provider_enabled': true,
        'provider_status': 'active',
        'user_name': 'Active Store',
      });
      await ApiService.loadToken();
      await tester.pumpAndSettle();

      expect(find.text('Manage Store'), findsWidgets);
      expect(find.text('Lender & Provider Hub'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProfilePage & AccountSettingsPage omit Reader/Student switchers for Customers', (
      tester,
    ) async {
      const size = Size(1280, 900);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({
        'auth_token': 'customer_jwt',
        'user_role': 'customer',
        'user_type': 'customer',
        'active_experience': 'customer',
        'user_name': 'Customer User',
        'user_email': 'cust@example.com',
      });
      await ApiService.loadToken();

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: size),
          child: MaterialApp(home: const ProfilePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Customer Account'), findsOneWidget);
      expect(find.text('Reader Mode'), findsNothing);
      expect(find.text('Student Mode'), findsNothing);
      expect(find.text('Reader Experience'), findsNothing);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: size),
          child: MaterialApp(
            home: BlocProvider<SettingsBloc>(
              create: (_) => sl<SettingsBloc>()..add(SettingsStarted()),
              child: const AccountSettingsPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Customer Account'), findsOneWidget);
      expect(find.text('Reader Experience'), findsNothing);
      expect(find.text('Student Experience'), findsNothing);
    });
  });
}

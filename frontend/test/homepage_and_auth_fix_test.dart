import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libri_flow/core/data/mock_catalog_datasource.dart';
import 'package:libri_flow/core/router/app_router.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/core/usecases/usecase.dart';
import 'package:libri_flow/core/utils/result.dart';
import 'package:libri_flow/core/widgets/tactile_footer.dart';
import 'package:libri_flow/features/book_details/domain/usecases/toggle_favorite.dart';
import 'package:libri_flow/features/home/domain/entities/book.dart';
import 'package:libri_flow/features/home/domain/usecases/get_catalog_books.dart';
import 'package:libri_flow/features/home/domain/usecases/get_categories.dart';
import 'package:libri_flow/features/home/domain/usecases/get_featured_books.dart';
import 'package:libri_flow/features/home/domain/usecases/watch_favorite_ids.dart';
import 'package:libri_flow/features/home/presentation/bloc/home_bloc.dart';
import 'package:libri_flow/features/home/presentation/pages/home_page.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_features_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_roles_entry_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class _FakeGetCatalogBooks extends Fake implements GetCatalogBooks {
  @override
  Future<Result<List<Book>>> call(GetCatalogBooksParams params) async =>
      Result.success(MockCatalogDataSource.books);
}

class _FakeToggleFavorite extends Fake implements ToggleFavorite {}

class _FakeWatchFavoriteIds extends Fake implements WatchFavoriteIds {
  @override
  Stream<Set<String>> call(NoParams params) => Stream.value(<String>{});
}

HomeBloc _buildTestHomeBloc() => HomeBloc(
  getFeaturedBooks: _FakeGetFeaturedBooks(),
  getCategories: _FakeGetCategories(),
  getCatalogBooks: _FakeGetCatalogBooks(),
  toggleFavorite: _FakeToggleFavorite(),
  watchFavoriteIds: _FakeWatchFavoriteIds(),
);

Widget _wrapViewport(Widget child, Size size) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: child,
    ),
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

  group('Public Homepage & Book Renting Relocation Tests', () {
    for (final entry in <String, Size>{
      'Mobile (360x800)': const Size(360, 800),
      'Tablet (768x1024)': const Size(768, 1024),
      'Desktop (1440x900)': const Size(1440, 900),
    }.entries) {
      testWidgets(
        'HomePage renders cleanly for unauthenticated visitor on ${entry.key}',
        (tester) async {
          tester.view.physicalSize = entry.value;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.pumpWidget(
            _wrapViewport(
              BlocProvider<HomeBloc>(
                create: (_) => _buildTestHomeBloc(),
                child: const HomePage(),
              ),
              entry.value,
            ),
          );
          await tester.pumpAndSettle();

          // Public actions and role entry points visible without signing in
          expect(find.text('Get Started'), findsWidgets);
          expect(find.text('Sign In'), findsWidgets);
          expect(find.byType(HomeRolesEntrySection), findsOneWidget);
          expect(find.text('Customer'), findsOneWidget);
          expect(find.text('Student'), findsOneWidget);
          expect(find.text('Reader'), findsNothing);
          expect(find.text('Provider'), findsOneWidget);

          // Dedicated Features section includes Book Renting
          expect(find.byType(HomeFeaturesSection), findsOneWidget);
          expect(find.text('Flexible Book Renting'), findsOneWidget);
          expect(find.text('BOOK RENTING'), findsOneWidget);
          expect(find.text('Browse Rentals →'), findsOneWidget);

          // Book-renting promotional shelf and Student-only tools removed from public homepage
          expect(find.text('Free Community Swaps'), findsNothing);
          expect(find.text('Semester Study Planner'), findsNothing);

          // Fake testimonials and fake user stats must not be rendered
          expect(find.textContaining('Riya, College Student'), findsNothing);
          expect(
            find.textContaining('ATHIYA • READER SINCE 2026'),
            findsNothing,
          );
          expect(
            find.textContaining('4,800+ Verified Exchanges'),
            findsNothing,
          );

          // Footer present cleanly
          expect(find.byType(TactileFooter), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Role-Based Routing, Stale Role Prevention & Admin Guard Tests', () {
    test(
      'Unauthenticated visitors stay on public homepage / and cannot open dashboards',
      () {
        expect(
          AppRouter.handleRedirect(
            loc: '/',
            isAuth: false,
            isGuest: false,
            userType: UserType.customer,
            role: UserRole.none,
            onboardingCompleted: false,
          ),
          isNull,
        );

        for (final protected in [
          '/customer',
          '/student',
          '/reader',
          '/provider',
          '/admin',
        ]) {
          expect(
            AppRouter.handleRedirect(
              loc: protected,
              isAuth: false,
              isGuest: false,
              userType: UserType.customer,
              role: UserRole.none,
              onboardingCompleted: false,
            ),
            equals('/welcome'),
            reason: '$protected must require authentication',
          );
        }
      },
    );

    test(
      'Stale persisted roles without valid token are cleared by loadToken()',
      () async {
        SharedPreferences.setMockInitialValues({
          'user_role': 'provider',
          'user_persona': 'student',
          'active_experience': 'student',
          'is_admin': true,
          'provider_enabled': true,
          'provider_status': 'active',
          'onboarding_completed': true,
        });

        await ApiService.loadToken();

        expect(ApiService.isLoggedIn, isFalse);
        expect(ApiService.role, equals(UserRole.none));
        expect(ApiService.isAdmin, isFalse);
        expect(ApiService.isProvider, isFalse);
        expect(ApiService.activeExperience, equals(UserType.customer));
        expect(ApiService.onboardingCompleted, isFalse);

        expect(
          AppRouter.handleRedirect(
            loc: '/',
            isAuth: ApiService.isLoggedIn,
            isGuest: ApiService.isGuest,
            userType: ApiService.userType,
            role: ApiService.role,
            onboardingCompleted: ApiService.onboardingCompleted,
            activeExperience: ApiService.activeExperience,
            isAdmin: ApiService.isAdmin,
            isProvider: ApiService.isProvider,
          ),
          isNull,
        );
      },
    );

    test('Admin authorization and routing are enforced', () {
      // Non-admin cannot access /admin
      expect(
        AppRouter.handleRedirect(
          loc: '/admin',
          isAuth: true,
          isGuest: false,
          userType: UserType.customer,
          role: UserRole.customer,
          onboardingCompleted: true,
          isAdmin: false,
        ),
        equals('/'),
      );

      // Admin logging in redirects to /admin and can stay on /admin
      expect(
        AppRouter.handleRedirect(
          loc: '/login',
          isAuth: true,
          isGuest: false,
          userType: UserType.customer,
          role: UserRole.customer,
          onboardingCompleted: true,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.handleRedirect(
          loc: '/admin',
          isAuth: true,
          isGuest: false,
          userType: UserType.customer,
          role: UserRole.customer,
          onboardingCompleted: true,
          isAdmin: true,
        ),
        isNull,
      );
    });

    test(
      'Customer, Student, Reader, and Provider all land on shared marketplace homepage / on login',
      () {
        // Customer -> /
        expect(
          AppRouter.handleRedirect(
            loc: '/login',
            isAuth: true,
            isGuest: false,
            userType: UserType.customer,
            role: UserRole.customer,
            onboardingCompleted: true,
            activeExperience: UserType.customer,
          ),
          equals('/'),
        );

        // Student (both incomplete & complete onboarding) -> / on login, while direct /student enforces onboarding
        expect(
          AppRouter.handleRedirect(
            loc: '/login',
            isAuth: true,
            isGuest: false,
            userType: UserType.student,
            role: UserRole.customer,
            onboardingCompleted: false,
            activeExperience: UserType.student,
          ),
          equals('/'),
        );
        expect(
          AppRouter.handleRedirect(
            loc: '/login',
            isAuth: true,
            isGuest: false,
            userType: UserType.student,
            role: UserRole.customer,
            onboardingCompleted: true,
            activeExperience: UserType.student,
          ),
          equals('/'),
        );
        expect(
          AppRouter.handleRedirect(
            loc: '/student',
            isAuth: true,
            isGuest: false,
            userType: UserType.student,
            role: UserRole.customer,
            onboardingCompleted: false,
            activeExperience: UserType.student,
          ),
          equals('/onboarding/student-preferences'),
        );

        // Legacy Reader (normalized to Customer) -> /
        expect(
          AppRouter.handleRedirect(
            loc: '/login',
            isAuth: true,
            isGuest: false,
            userType: ApiService.parseUserType('reader'),
            role: UserRole.customer,
            onboardingCompleted: true,
            activeExperience: ApiService.parseUserType('reader'),
          ),
          equals('/'),
        );

        // Provider -> / (never auto-redirected to /provider), deliberate /provider is allowed
        expect(
          AppRouter.handleRedirect(
            loc: '/login',
            isAuth: true,
            isGuest: false,
            userType: UserType.customer,
            role: UserRole.provider,
            onboardingCompleted: true,
            isProvider: true,
          ),
          equals('/'),
        );
        expect(
          AppRouter.handleRedirect(
            loc: '/provider',
            isAuth: true,
            isGuest: false,
            userType: UserType.customer,
            role: UserRole.provider,
            onboardingCompleted: true,
            isProvider: true,
          ),
          isNull,
        );
      },
    );

    test(
      'Valid Customer session persists across refresh and clears cleanly on logout',
      () async {
        SharedPreferences.setMockInitialValues({
          'auth_token': 'valid_customer_jwt',
          'user_type': 'customer',
          'active_experience': 'customer',
          'user_role': 'customer',
          'onboarding_completed': true,
          'is_admin': false,
          'provider_enabled': false,
        });

        await ApiService.loadToken();
        expect(ApiService.isLoggedIn, isTrue);
        expect(ApiService.userType, equals(UserType.customer));
        expect(ApiService.activeExperience, equals(UserType.customer));

        // Authenticated Customer stays on marketplace homepage /
        expect(
          AppRouter.handleRedirect(
            loc: '/',
            isAuth: ApiService.isLoggedIn,
            isGuest: ApiService.isGuest,
            userType: ApiService.userType,
            role: ApiService.role,
            onboardingCompleted: ApiService.onboardingCompleted,
            activeExperience: ApiService.activeExperience,
            isAdmin: ApiService.isAdmin,
            isProvider: ApiService.isProvider,
          ),
          isNull,
        );

        // Logout clears auth token and resets user flags cleanly
        await ApiService.logout();
        expect(ApiService.isLoggedIn, isFalse);
        expect(ApiService.isAdmin, isFalse);
        expect(ApiService.isProvider, isFalse);
        expect(
          AppRouter.handleRedirect(
            loc: '/student',
            isAuth: ApiService.isLoggedIn,
            isGuest: ApiService.isGuest,
            userType: ApiService.userType,
            role: ApiService.role,
            onboardingCompleted: ApiService.onboardingCompleted,
          ),
          equals('/welcome'),
        );
      },
    );

    test(
      'Student-only routes strictly isolate Customers, Readers, and Guests while Student keeps full marketplace',
      () {
        const studentOnlyRoutes = [
          '/student',
          '/planner',
          '/semester-planner',
          '/plans',
          '/study-assistant',
          '/student/study-assistant',
          '/onboarding/student-preferences',
          '/student/onboarding',
        ];

        // 1. Unauthenticated visitors and Guests blocked from Student-only & protected routes
        for (final route in [
          ...studentOnlyRoutes,
          '/checkout',
          '/cart',
          '/profile',
          '/account',
          '/library',
          '/favorites',
          '/orders',
        ]) {
          expect(
            AppRouter.handleRedirect(
              loc: route,
              isAuth: false,
              isGuest: true,
              userType: UserType.customer,
              role: UserRole.none,
              onboardingCompleted: false,
            ),
            equals('/welcome'),
            reason: 'Guest must be blocked from protected route $route',
          );
        }

        // 2. Customer (and stale activeExperience) redirected away from all Student-only routes
        for (final route in studentOnlyRoutes) {
          expect(
            AppRouter.handleRedirect(
              loc: route,
              isAuth: true,
              isGuest: false,
              userType: UserType.customer,
              role: UserRole.customer,
              onboardingCompleted: true,
              activeExperience: UserType.customer,
            ),
            equals('/'),
            reason: 'Customer must not access student-only route $route',
          );
          expect(
            AppRouter.handleRedirect(
              loc: route,
              isAuth: true,
              isGuest: false,
              userType: UserType.customer,
              role: UserRole.customer,
              onboardingCompleted: true,
              activeExperience: UserType.student,
            ),
            equals('/'),
            reason: 'Stale student activeExperience must not grant Customer access to $route',
          );
        }

        // 3. Onboarded Student accesses Student tools + ALL Customer marketplace routes
        for (final route in [
          ...['/student', '/semester-planner', '/study-assistant'],
          ...[
            '/browse',
            '/categories',
            '/customer',
            '/cart',
            '/checkout',
            '/library',
            '/favorites',
            '/orders',
            '/order-history',
            '/profile',
          ],
        ]) {
          expect(
            AppRouter.handleRedirect(
              loc: route,
              isAuth: true,
              isGuest: false,
              userType: UserType.student,
              role: UserRole.customer,
              onboardingCompleted: true,
              activeExperience: UserType.student,
            ),
            isNull,
            reason: 'Onboarded student must retain access to $route',
          );
        }
      },
    );
  });
}

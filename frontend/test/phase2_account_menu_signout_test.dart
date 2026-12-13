import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:libri_flow/core/config/app_config.dart';
import 'package:libri_flow/core/di/service_locator.dart';
import 'package:libri_flow/core/error/failures.dart';
import 'package:libri_flow/core/network/api_client.dart';
import 'package:libri_flow/core/router/app_router.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/core/widgets/account_menu.dart';
import 'package:libri_flow/core/widgets/desktop_top_nav_bar.dart';
import 'package:libri_flow/core/widgets/mobile_top_nav_bar.dart';
import 'package:libri_flow/features/account_settings/presentation/bloc/settings_bloc.dart';
import 'package:libri_flow/features/account_settings/presentation/pages/account_settings_page.dart';
import 'package:libri_flow/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:libri_flow/features/profile/presentation/pages/profile_page.dart';
import 'package:libri_flow/features/profile/presentation/pages/provider_dashboard_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _seedAuthenticatedSession({
  String token = 'jwt-test-token',
  UserRole role = UserRole.customer,
  UserType userType = UserType.customer,
  UserType? activeExperience,
  bool providerEnabled = false,
  String providerStatus = 'not_enrolled',
  bool isAdmin = false,
  bool onboardingCompleted = true,
  String name = 'Test Customer',
}) async {
  final exp = activeExperience ?? userType;
  SharedPreferences.setMockInitialValues({
    'auth_token': token,
    'refresh_token': 'refresh-test-token',
    'user_role': role.name,
    'user_type': userType.name,
    'user_persona': userType.name,
    'active_experience': exp.name,
    'provider_enabled': providerEnabled,
    'provider_status': providerStatus,
    'is_admin': isAdmin,
    'onboarding_completed': onboardingCompleted,
    'user_name': name,
    'settings_fullName': name,
    'settings_email': 'customer@example.com',
    'settings_phone': '+91 90000 00000',
    'settings_address': 'Bengaluru',
    'settings_bio': 'Book lover',
    'settings_avatarUrl': '',
  });
  await ApiService.loadToken();
}

GoRouter _buildTestRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: Listenable.merge([
      ApiService.authState,
      ApiService.roleState,
      ApiService.userTypeState,
      ApiService.experienceState,
      ApiService.providerState,
      ApiService.onboardingState,
      ApiService.adminState,
    ]),
    redirect: (context, state) {
      return AppRouter.handleRedirect(
        loc: state.uri.path,
        isAuth: ApiService.isLoggedIn,
        isGuest: ApiService.isGuest,
        userType: ApiService.userType,
        activeExperience: ApiService.activeExperience,
        role: ApiService.role,
        isAdmin: ApiService.isAdmin,
        isProvider: ApiService.isProvider,
        onboardingCompleted: ApiService.onboardingCompleted,
      );
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 960;
            return Scaffold(
              appBar: isDesktop
                  ? const PreferredSize(
                      preferredSize: Size.fromHeight(64),
                      child: DesktopTopNavBar(),
                    )
                  : const MobileTopNavBar(),
              drawer: isDesktop ? null : const TactileMobileDrawer(),
              body: const Center(child: Text('PUBLIC_MARKETPLACE_HOME')),
            );
          },
        ),
      ),
      GoRoute(
        path: '/mobile-host',
        builder: (context, state) => Scaffold(
          appBar: const MobileTopNavBar(),
          drawer: const TactileMobileDrawer(),
          body: const Center(child: Text('MOBILE_HOST_PAGE')),
        ),
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('WELCOME_AUTH_GATE'))),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: '/account-settings',
        builder: (context, state) => BlocProvider<SettingsBloc>(
          create: (_) => sl<SettingsBloc>()..add(SettingsStarted()),
          child: const AccountSettingsPage(),
        ),
      ),
      GoRoute(
        path: '/provider',
        builder: (context, state) => const ProviderDashboardPage(),
      ),
      GoRoute(
        path: '/order-history',
        builder: (context, state) =>
            const Scaffold(body: Text('ORDER_HISTORY')),
      ),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const Scaffold(body: Text('SAVED_BOOKS')),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const Scaffold(body: Text('ADMIN_HUB')),
      ),
      GoRoute(
        path: '/student',
        builder: (context, state) => const Scaffold(body: Text('STUDENT_HUB')),
      ),
      GoRoute(
        path: '/reader',
        builder: (context, state) => const Scaffold(body: Text('READER_HUB')),
      ),
      GoRoute(
        path: '/customer',
        builder: (context, state) => const Scaffold(body: Text('CUSTOMER_HUB')),
      ),
    ],
  );
}

Widget _wrapWithRouter(GoRouter router) {
  return MultiBlocProvider(
    providers: [BlocProvider<CartBloc>(create: (_) => sl<CartBloc>())],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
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

  tearDown(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.logout();
  });

  group('Phase 2 — Consistent Account Menu Items', () {
    testWidgets(
      'Desktop account menu shows consistent items and gates Manage Store strictly to authorized Providers',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // 1. Standard Customer (not a provider)
        await _seedAuthenticatedSession(
          role: UserRole.customer,
          userType: UserType.customer,
          providerEnabled: false,
          providerStatus: 'not_enrolled',
        );

        final router = _buildTestRouter(initialLocation: '/');
        await tester.pumpWidget(_wrapWithRouter(router));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('desktop_account_menu_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('My Profile'), findsOneWidget);
        expect(find.text('My Orders'), findsOneWidget);
        expect(find.text('Saved Books'), findsOneWidget);
        expect(find.text('Account Settings'), findsOneWidget);
        expect(find.text('Sign Out'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(PopupMenuItem<AccountMenuAction>),
            matching: find.text('Manage Store'),
          ),
          findsNothing,
        );

        // Close popup menu
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // 2. Pending Provider must NOT see Manage Store
        await _seedAuthenticatedSession(
          role: UserRole.customer,
          userType: UserType.customer,
          providerEnabled: true,
          providerStatus: 'pending_approval',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey('desktop_account_menu_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(PopupMenuItem<AccountMenuAction>),
            matching: find.text('Manage Store'),
          ),
          findsNothing,
        );

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // 3. Authorized Provider sees Manage Store
        await _seedAuthenticatedSession(
          role: UserRole.provider,
          userType: UserType.customer,
          providerEnabled: true,
          providerStatus: 'active',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey('desktop_account_menu_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('My Profile'), findsOneWidget);
        expect(find.text('My Orders'), findsOneWidget);
        expect(find.text('Saved Books'), findsOneWidget);
        expect(find.text('Account Settings'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(PopupMenuItem<AccountMenuAction>),
            matching: find.text('Manage Store'),
          ),
          findsOneWidget,
        );
        expect(find.text('Sign Out'), findsOneWidget);
      },
    );

    testWidgets(
      'Mobile avatar menu and drawer expose the exact same account menu items',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await _seedAuthenticatedSession(
          role: UserRole.provider,
          userType: UserType.customer,
          providerEnabled: true,
          providerStatus: 'active',
        );

        final router = _buildTestRouter(initialLocation: '/mobile-host');
        await tester.pumpWidget(_wrapWithRouter(router));
        await tester.pumpAndSettle();

        // Mobile avatar menu
        await tester.tap(
          find.byKey(const ValueKey('mobile_account_menu_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('My Profile'), findsOneWidget);
        expect(find.text('My Orders'), findsOneWidget);
        expect(find.text('Saved Books'), findsOneWidget);
        expect(find.text('Account Settings'), findsOneWidget);
        expect(find.text('Manage Store'), findsOneWidget);
        expect(find.text('Sign Out'), findsOneWidget);

        // Dismiss popup menu, then open mobile drawer
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.menu_rounded));
        await tester.pumpAndSettle();

        final drawerScrollable = find.descendant(
          of: find.byType(TactileMobileDrawer),
          matching: find.byType(Scrollable),
        );
        for (final label in [
          'My Profile',
          'My Orders',
          'Saved Books',
          'Account Settings',
        ]) {
          final itemFinder = find.descendant(
            of: find.byType(TactileMobileDrawer),
            matching: find.text(label),
          );
          await tester.scrollUntilVisible(
            itemFinder,
            150,
            scrollable: drawerScrollable,
          );
          await tester.pumpAndSettle();
          expect(itemFinder, findsOneWidget);
        }

        await tester.drag(drawerScrollable, const Offset(0, -150));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(TactileMobileDrawer),
            matching: find.text('Manage Store'),
          ),
          findsAtLeastNWidgets(1),
        );

        expect(
          find.byKey(const ValueKey('mobile_drawer_sign_out_button')),
          findsOneWidget,
        );
      },
    );
  });

  group('Phase 2 — Unified Sign Out Flows & Homepage Redirect', () {
    testWidgets(
      'Sign out from Desktop navigation clears session, resets Customer role safely, and returns to /',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await _seedAuthenticatedSession(
          role: UserRole.customer,
          userType: UserType.customer,
          providerEnabled: true,
          providerStatus: 'active',
        );

        final router = _buildTestRouter(initialLocation: '/');
        await tester.pumpWidget(_wrapWithRouter(router));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('desktop_account_menu_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign Out'));
        await tester.pumpAndSettle();

        expect(ApiService.isLoggedIn, isFalse);
        expect(ApiService.token, isNull);
        expect(ApiService.authState.value, isFalse);
        expect(ApiService.userType, equals(UserType.customer));
        expect(ApiService.userTypeState.value, equals(UserType.customer));
        expect(ApiService.activeExperience, equals(UserType.customer));
        expect(ApiService.role, equals(UserRole.none));
        expect(ApiService.providerEnabled, isFalse);
        expect(ApiService.isProvider, isFalse);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('auth_token'), isNull);
        expect(prefs.getString('settings_fullName'), isNull);
        expect(prefs.getString('settings_email'), isNull);
        expect(prefs.getString('settings_phone'), isNull);
        expect(prefs.getString('settings_address'), isNull);
        expect(prefs.getString('settings_bio'), isNull);
        expect(prefs.getString('settings_avatarUrl'), isNull);

        expect(router.routeInformationProvider.value.uri.path, equals('/'));
        expect(find.text('PUBLIC_MARKETPLACE_HOME'), findsOneWidget);
      },
    );

    testWidgets(
      'Sign out from Mobile avatar menu and Mobile drawer both clear session and navigate to /',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // 1. Mobile avatar menu
        await _seedAuthenticatedSession(
          role: UserRole.customer,
          userType: UserType.customer,
        );

        var router = _buildTestRouter(initialLocation: '/mobile-host');
        await tester.pumpWidget(_wrapWithRouter(router));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('mobile_account_menu_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign Out'));
        await tester.pumpAndSettle();

        expect(ApiService.isLoggedIn, isFalse);
        expect(ApiService.userType, equals(UserType.customer));
        expect(router.routeInformationProvider.value.uri.path, equals('/'));
        expect(find.text('PUBLIC_MARKETPLACE_HOME'), findsOneWidget);

        // 2. Mobile drawer
        await _seedAuthenticatedSession(
          role: UserRole.customer,
          userType: UserType.customer,
        );

        router = _buildTestRouter(initialLocation: '/mobile-host');
        await tester.pumpWidget(_wrapWithRouter(router));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.menu_rounded));
        await tester.pumpAndSettle();

        final drawerScrollable = find.descendant(
          of: find.byType(TactileMobileDrawer),
          matching: find.byType(Scrollable),
        );
        final drawerSignOut = find.byKey(
          const ValueKey('mobile_drawer_sign_out_button'),
        );
        await tester.scrollUntilVisible(
          drawerSignOut,
          250,
          scrollable: drawerScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(drawerSignOut);
        await tester.pumpAndSettle();

        expect(ApiService.isLoggedIn, isFalse);
        expect(ApiService.userType, equals(UserType.customer));
        expect(router.routeInformationProvider.value.uri.path, equals('/'));
        expect(find.text('PUBLIC_MARKETPLACE_HOME'), findsOneWidget);
      },
    );

    testWidgets(
      'Sign out from Account Settings clears session and returns to public marketplace homepage /',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await _seedAuthenticatedSession(
          role: UserRole.customer,
          userType: UserType.customer,
        );

        final router = _buildTestRouter(initialLocation: '/account-settings');
        await tester.pumpWidget(_wrapWithRouter(router));
        await tester.pumpAndSettle();

        final signOutBtn = find.byKey(
          const ValueKey('account_settings_sign_out_button'),
        );
        expect(signOutBtn, findsOneWidget);
        await tester.ensureVisible(signOutBtn);
        await tester.tap(signOutBtn);
        await tester.pumpAndSettle();

        expect(ApiService.isLoggedIn, isFalse);
        expect(ApiService.userType, equals(UserType.customer));
        expect(router.routeInformationProvider.value.uri.path, equals('/'));
        expect(find.text('PUBLIC_MARKETPLACE_HOME'), findsOneWidget);
      },
    );

    testWidgets(
      'Sign out from Provider Dashboard (AppBar & Settings tab) clears provider mode and returns to /',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // 1. Provider AppBar Sign Out
        await _seedAuthenticatedSession(
          role: UserRole.provider,
          userType: UserType.customer,
          providerEnabled: true,
          providerStatus: 'active',
        );

        var router = _buildTestRouter(initialLocation: '/provider');
        await tester.pumpWidget(_wrapWithRouter(router));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('provider_appbar_sign_out_button')),
        );
        await tester.pumpAndSettle();

        expect(ApiService.isLoggedIn, isFalse);
        expect(ApiService.isProvider, isFalse);
        expect(ApiService.providerEnabled, isFalse);
        expect(ApiService.userType, equals(UserType.customer));
        expect(router.routeInformationProvider.value.uri.path, equals('/'));
        expect(find.text('PUBLIC_MARKETPLACE_HOME'), findsOneWidget);

        // 2. Provider Settings Tab Sign Out
        await _seedAuthenticatedSession(
          role: UserRole.provider,
          userType: UserType.customer,
          providerEnabled: true,
          providerStatus: 'active',
        );

        router = _buildTestRouter(initialLocation: '/provider');
        await tester.pumpWidget(_wrapWithRouter(router));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Profile & Settings'));
        await tester.pumpAndSettle();

        final providerSettingsSignOut = find.byKey(
          const ValueKey('provider_settings_sign_out_button'),
        );
        expect(providerSettingsSignOut, findsOneWidget);
        await tester.ensureVisible(providerSettingsSignOut);
        await tester.tap(providerSettingsSignOut);
        await tester.pumpAndSettle();

        expect(ApiService.isLoggedIn, isFalse);
        expect(ApiService.isProvider, isFalse);
        expect(ApiService.providerEnabled, isFalse);
        expect(ApiService.userType, equals(UserType.customer));
        expect(router.routeInformationProvider.value.uri.path, equals('/'));
        expect(find.text('PUBLIC_MARKETPLACE_HOME'), findsOneWidget);
      },
    );
  });

  group(
    'Phase 2 — Protected Route Guard, Browser Back, Refresh Stability & Role Re-Login',
    () {
      testWidgets(
        'Protected pages remain inaccessible via route restoration / back navigation after logout',
        (tester) async {
          tester.view.physicalSize = const Size(1280, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await _seedAuthenticatedSession(
            role: UserRole.customer,
            userType: UserType.customer,
          );

          final router = _buildTestRouter(initialLocation: '/account-settings');
          await tester.pumpWidget(_wrapWithRouter(router));
          await tester.pumpAndSettle();

          expect(
            router.routeInformationProvider.value.uri.path,
            equals('/account-settings'),
          );

          final signOutBtn = find.byKey(
            const ValueKey('account_settings_sign_out_button'),
          );
          await tester.ensureVisible(signOutBtn);
          await tester.tap(signOutBtn);
          await tester.pumpAndSettle();

          expect(router.routeInformationProvider.value.uri.path, equals('/'));

          // Simulate browser back navigation attempting to re-open protected pages
          for (final protected in [
            '/account-settings',
            '/profile',
            '/provider',
            '/order-history',
            '/favorites',
            '/admin',
          ]) {
            await router.routeInformationProvider.didPushRouteInformation(
              RouteInformation(uri: Uri.parse(protected)),
            );
            await tester.pumpAndSettle();
            expect(
              router.routeInformationProvider.value.uri.path,
              equals('/welcome'),
              reason:
                  'Unauthenticated back navigation to $protected must redirect away',
            );
          }

          // Verify defensive page guards if mounted while signed out
          await tester.pumpWidget(const MaterialApp(home: ProfilePage()));
          await tester.pump();
          expect(find.text('You are signed out'), findsOneWidget);
          expect(find.text('Athiya Tabassum'), findsNothing);
        },
      );

      test(
        'AppRouter.handleRedirect blocks all protected routes after logout without logging out on 403 or refresh errors',
        () async {
          const allProtectedRoutes = [
            '/profile',
            '/account-settings',
            '/order-history',
            '/favorites',
            '/library',
            '/provider',
            '/lender',
            '/admin',
            '/student',
            '/reader',
            '/customer',
            '/report-issue',
            '/feedback',
          ];

          for (final route in allProtectedRoutes) {
            expect(
              AppRouter.handleRedirect(
                loc: route,
                isAuth: false,
                isGuest: false,
                userType: UserType.customer,
                role: UserRole.none,
                onboardingCompleted: false,
              ),
              equals('/welcome'),
              reason: 'Route $route must not remain accessible after logout',
            );
          }

          // Transient refresh error / missing refresh token must NOT log out active session
          await _seedAuthenticatedSession(
            token: 'valid-token-stay-signed-in',
            role: UserRole.customer,
            userType: UserType.customer,
          );
          ApiService.refreshToken = null;
          final refreshedWithoutToken = await ApiService.refreshAccessToken();
          expect(refreshedWithoutToken, isFalse);
          expect(ApiService.isLoggedIn, isTrue);

          // Unreachable auth server during refresh must NOT clear user session
          ApiService.refreshToken = 'unreachable-refresh-token';
          final refreshedOnError = await ApiService.refreshAccessToken();
          expect(refreshedOnError, isFalse);
          expect(ApiService.isLoggedIn, isTrue);

          // ApiClient 403 authorization refusal must NOT log out active session
          final mockForbiddenClient = ApiClient(
            baseUrl: 'https://api.example.com',
            httpClient: MockClient(
              (_) async => http.Response('{"detail":"Forbidden"}', 403),
            ),
          );
          await expectLater(
            mockForbiddenClient.getJson('/admin/stats'),
            throwsA(isA<ServerFailure>()),
          );
          expect(ApiService.isLoggedIn, isTrue);
        },
      );

      test(
        'Fresh login after logout restores Customer, Student, Reader, Provider, and Admin roles cleanly',
        () async {
          // Logout first
          await _seedAuthenticatedSession();
          await ApiService.logout();
          expect(ApiService.isLoggedIn, isFalse);
          expect(ApiService.userType, equals(UserType.customer));

          // Fresh login for each role
          final roleCases =
              <
                ({
                  UserRole role,
                  UserType userType,
                  bool providerEnabled,
                  String providerStatus,
                  bool isAdmin,
                  String targetProtectedRoute,
                })
              >[
                (
                  role: UserRole.customer,
                  userType: UserType.customer,
                  providerEnabled: false,
                  providerStatus: 'not_enrolled',
                  isAdmin: false,
                  targetProtectedRoute: '/customer',
                ),
                (
                  role: UserRole.customer,
                  userType: UserType.student,
                  providerEnabled: false,
                  providerStatus: 'not_enrolled',
                  isAdmin: false,
                  targetProtectedRoute: '/student',
                ),
                (
                  role: UserRole.customer,
                  userType: UserType.customer,
                  providerEnabled: false,
                  providerStatus: 'not_enrolled',
                  isAdmin: false,
                  targetProtectedRoute: '/library',
                ),
                (
                  role: UserRole.provider,
                  userType: UserType.customer,
                  providerEnabled: true,
                  providerStatus: 'active',
                  isAdmin: false,
                  targetProtectedRoute: '/provider',
                ),
                (
                  role: UserRole.customer,
                  userType: UserType.customer,
                  providerEnabled: false,
                  providerStatus: 'not_enrolled',
                  isAdmin: true,
                  targetProtectedRoute: '/admin',
                ),
              ];

          for (final c in roleCases) {
            await _seedAuthenticatedSession(
              token: 'fresh-token-${c.userType.name}-${c.role.name}',
              role: c.role,
              userType: c.userType,
              providerEnabled: c.providerEnabled,
              providerStatus: c.providerStatus,
              isAdmin: c.isAdmin,
              onboardingCompleted: true,
            );

            expect(ApiService.isLoggedIn, isTrue);
            expect(
              AppRouter.handleRedirect(
                loc: '/',
                isAuth: ApiService.isLoggedIn,
                isGuest: ApiService.isGuest,
                userType: ApiService.userType,
                activeExperience: ApiService.activeExperience,
                role: ApiService.role,
                isAdmin: ApiService.isAdmin,
                isProvider: ApiService.isProvider,
                onboardingCompleted: ApiService.onboardingCompleted,
              ),
              isNull,
              reason: 'All roles land cleanly on public marketplace /',
            );
            expect(
              AppRouter.handleRedirect(
                loc: c.targetProtectedRoute,
                isAuth: ApiService.isLoggedIn,
                isGuest: ApiService.isGuest,
                userType: ApiService.userType,
                activeExperience: ApiService.activeExperience,
                role: ApiService.role,
                isAdmin: ApiService.isAdmin,
                isProvider: ApiService.isProvider,
                onboardingCompleted: ApiService.onboardingCompleted,
              ),
              isNull,
              reason:
                  'Authorized route ${c.targetProtectedRoute} accessible after fresh login',
            );

            await ApiService.logout();
            expect(ApiService.isLoggedIn, isFalse);
            expect(ApiService.userType, equals(UserType.customer));
          }
        },
      );
    },
  );
}

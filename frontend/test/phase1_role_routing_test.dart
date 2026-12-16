import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:libri_flow/core/router/app_router.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/core/widgets/desktop_top_nav_bar.dart';
import 'package:libri_flow/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:libri_flow/features/cart/presentation/bloc/cart_state.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_roles_entry_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_sell_cta_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCartBloc extends Fake implements CartBloc {
  @override
  CartState get state => CartInitial();

  @override
  Stream<CartState> get stream => const Stream<CartState>.empty();

  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.logout();
  });

  group('Phase 1 — Login & Persisted Session Routing to Shared Homepage (/)', () {
    test(
      'Customer, Student (incomplete/complete), and Provider all route to / on login and stay on /',
      () async {
        // 1. Customer (even with providerEnabled capability)
        SharedPreferences.setMockInitialValues({
          'auth_token': 'cust_jwt',
          'user_role': 'customer',
          'user_persona': 'customer',
          'active_experience': 'customer',
          'provider_enabled': true,
          'provider_status': 'active',
          'onboarding_completed': true,
        });
        await ApiService.loadToken();
        expect(ApiService.role, equals(UserRole.customer));
        expect(ApiService.providerEnabled, isTrue);
        expect(
          ApiService.isProvider,
          isTrue,
          reason: 'providerEnabled + active acts as capability',
        );

        expect(
          AppRouter.handleRedirect(
            loc: '/login',
            isAuth: ApiService.isLoggedIn,
            isGuest: ApiService.isGuest,
            userType: ApiService.userType,
            role: ApiService.role,
            onboardingCompleted: ApiService.onboardingCompleted,
            activeExperience: ApiService.activeExperience,
            isAdmin: ApiService.isAdmin,
            isProvider: ApiService.isProvider,
          ),
          equals('/'),
          reason:
              'Customer with provider capability must land on / on login, never auto-redirected to /provider',
        );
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

        // 2. Student (incomplete onboarding)
        SharedPreferences.setMockInitialValues({
          'auth_token': 'student_jwt_1',
          'user_role': 'customer',
          'user_persona': 'student',
          'active_experience': 'student',
          'onboarding_completed': false,
        });
        await ApiService.loadToken();
        expect(
          AppRouter.handleRedirect(
            loc: '/login',
            isAuth: ApiService.isLoggedIn,
            isGuest: ApiService.isGuest,
            userType: ApiService.userType,
            role: ApiService.role,
            onboardingCompleted: ApiService.onboardingCompleted,
            activeExperience: ApiService.activeExperience,
            isAdmin: ApiService.isAdmin,
            isProvider: ApiService.isProvider,
          ),
          equals('/'),
        );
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
          reason:
              'Students are never auto-redirected away from the shared homepage /',
        );

        // 3. Student (completed onboarding)
        SharedPreferences.setMockInitialValues({
          'auth_token': 'student_jwt_2',
          'user_role': 'customer',
          'user_persona': 'student',
          'active_experience': 'student',
          'onboarding_completed': true,
        });
        await ApiService.loadToken();
        expect(
          AppRouter.handleRedirect(
            loc: '/login',
            isAuth: ApiService.isLoggedIn,
            isGuest: ApiService.isGuest,
            userType: ApiService.userType,
            role: ApiService.role,
            onboardingCompleted: ApiService.onboardingCompleted,
            activeExperience: ApiService.activeExperience,
            isAdmin: ApiService.isAdmin,
            isProvider: ApiService.isProvider,
          ),
          equals('/'),
        );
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

        // 4. Provider
        SharedPreferences.setMockInitialValues({
          'auth_token': 'provider_jwt',
          'user_role': 'provider',
          'user_persona': 'customer',
          'provider_enabled': true,
          'provider_status': 'active',
          'onboarding_completed': true,
        });
        await ApiService.loadToken();
        expect(
          AppRouter.handleRedirect(
            loc: '/login',
            isAuth: ApiService.isLoggedIn,
            isGuest: ApiService.isGuest,
            userType: ApiService.userType,
            role: ApiService.role,
            onboardingCompleted: ApiService.onboardingCompleted,
            activeExperience: ApiService.activeExperience,
            isAdmin: ApiService.isAdmin,
            isProvider: ApiService.isProvider,
          ),
          equals('/'),
        );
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
  });

  group('Phase 1 — /provider & /lender Authorization Guards', () {
    test(
      'Unauthenticated, Customer, Student, and unapproved Provider are blocked from /provider and /lender',
      () async {
        // Unauthenticated -> /welcome
        for (final route in [
          '/provider',
          '/provider/inventory',
          '/lender',
          '/lender/requests',
        ]) {
          expect(
            AppRouter.handleRedirect(
              loc: route,
              isAuth: false,
              isGuest: false,
              userType: UserType.customer,
              role: UserRole.none,
              onboardingCompleted: false,
              isProvider: false,
            ),
            equals('/welcome'),
          );
        }

        // Customer -> /
        for (final route in ['/provider', '/lender']) {
          expect(
            AppRouter.handleRedirect(
              loc: route,
              isAuth: true,
              isGuest: false,
              userType: UserType.customer,
              role: UserRole.customer,
              onboardingCompleted: true,
              activeExperience: UserType.customer,
              isProvider: false,
            ),
            equals('/'),
          );
        }

        // Student -> /
        for (final route in ['/provider', '/lender']) {
          expect(
            AppRouter.handleRedirect(
              loc: route,
              isAuth: true,
              isGuest: false,
              userType: UserType.student,
              role: UserRole.customer,
              onboardingCompleted: true,
              activeExperience: UserType.student,
              isProvider: false,
            ),
            equals('/'),
          );
        }

        // Unapproved provider statuses (pending, pending_approval, rejected, suspended)
        for (final blockedStatus in [
          'pending',
          'pending_approval',
          'rejected',
          'suspended',
        ]) {
          SharedPreferences.setMockInitialValues({
            'auth_token': 'blocked_prov_jwt',
            'user_role': 'provider',
            'provider_enabled': true,
            'provider_status': blockedStatus,
          });
          await ApiService.loadToken();
          expect(
            ApiService.isProvider,
            isFalse,
            reason:
                '$blockedStatus provider must not have active provider permission',
          );

          for (final route in ['/provider', '/lender']) {
            expect(
              AppRouter.handleRedirect(
                loc: route,
                isAuth: ApiService.isLoggedIn,
                isGuest: ApiService.isGuest,
                userType: ApiService.userType,
                role: ApiService.role,
                onboardingCompleted: ApiService.onboardingCompleted,
                activeExperience: ApiService.activeExperience,
                isAdmin: ApiService.isAdmin,
                isProvider: ApiService.isProvider,
              ),
              equals('/'),
              reason: '$blockedStatus provider must be blocked from $route',
            );
          }
        }
      },
    );

    test(
      'Approved Provider can deliberately open /provider and /lender',
      () async {
        SharedPreferences.setMockInitialValues({
          'auth_token': 'approved_prov_jwt',
          'user_role': 'provider',
          'provider_enabled': true,
          'provider_status': 'active',
          'onboarding_completed': true,
        });
        await ApiService.loadToken();
        expect(ApiService.isProvider, isTrue);

        for (final route in ['/provider', '/lender']) {
          expect(
            AppRouter.handleRedirect(
              loc: route,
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
        }
      },
    );
  });

  group('Phase 1 — Marketplace Back & Admin/Student Protections', () {
    test(
      'Switching from Provider to Customer avoids any /provider redirect loop',
      () async {
        SharedPreferences.setMockInitialValues({
          'auth_token': 'provider_jwt',
          'user_role': 'provider',
          'user_persona': 'customer',
          'provider_enabled': true,
          'provider_status': 'active',
          'onboarding_completed': true,
        });
        await ApiService.loadToken();
        expect(ApiService.role, equals(UserRole.provider));

        // Switch back to Customer marketplace role
        await ApiService.switchRole(UserRole.customer);
        expect(ApiService.role, equals(UserRole.customer));
        expect(ApiService.activeExperience, equals(UserType.customer));
        expect(
          ApiService.providerEnabled,
          isTrue,
          reason: 'Capability flag stays intact for explicit Manage Store',
        );

        // Landing on / after switching to Customer stays on / without redirecting to /provider
        final decision = AppRouter.handleRedirect(
          loc: '/',
          isAuth: ApiService.isLoggedIn,
          isGuest: ApiService.isGuest,
          userType: ApiService.userType,
          role: ApiService.role,
          onboardingCompleted: ApiService.onboardingCompleted,
          activeExperience: ApiService.activeExperience,
          isAdmin: ApiService.isAdmin,
          isProvider: ApiService.isProvider,
        );
        expect(decision, isNull);
      },
    );

    test('Admin and Student-only route protections remain intact', () {
      // Non-admin blocked from /admin
      expect(
        AppRouter.handleRedirect(
          loc: '/admin',
          isAuth: true,
          isGuest: false,
          userType: UserType.customer,
          role: UserRole.provider,
          onboardingCompleted: true,
          isAdmin: false,
          isProvider: true,
        ),
        equals('/'),
      );

      // Admin login -> /admin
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

      // Customer blocked from /student
      expect(
        AppRouter.handleRedirect(
          loc: '/student',
          isAuth: true,
          isGuest: false,
          userType: UserType.customer,
          role: UserRole.customer,
          onboardingCompleted: true,
          activeExperience: UserType.customer,
        ),
        equals('/'),
      );

      // Onboarded Student retains /student
      expect(
        AppRouter.handleRedirect(
          loc: '/student',
          isAuth: true,
          isGuest: false,
          userType: UserType.student,
          role: UserRole.customer,
          onboardingCompleted: true,
          activeExperience: UserType.student,
        ),
        isNull,
      );
    });
  });

  group('Phase 1 — Manage Store Explicit Entry UI Verification', () {
    Widget buildRoutedTestWidget(Widget child) {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(body: child),
          ),
          GoRoute(
            path: '/provider',
            builder: (_, _) => const Scaffold(body: Text('PROVIDER_PAGE')),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const Scaffold(body: Text('PROFILE_PAGE')),
          ),
        ],
      );
      return BlocProvider<CartBloc>.value(
        value: _FakeCartBloc(),
        child: MaterialApp.router(routerConfig: router),
      );
    }

    testWidgets(
      'DesktopTopNavBar hides Manage Store for Customer and shows Manage Store for approved Provider',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1400, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // Customer without provider permission
        SharedPreferences.setMockInitialValues({
          'auth_token': 'cust_jwt',
          'user_role': 'customer',
          'user_persona': 'customer',
          'active_experience': 'customer',
          'provider_enabled': false,
        });
        await ApiService.loadToken();

        await tester.pumpWidget(
          buildRoutedTestWidget(const DesktopTopNavBar()),
        );
        await tester.pump();
        expect(find.text('Manage Store'), findsNothing);
        expect(find.text('Provider Studio'), findsNothing);

        // Approved Provider
        SharedPreferences.setMockInitialValues({
          'auth_token': 'prov_jwt',
          'user_role': 'provider',
          'user_persona': 'customer',
          'active_experience': 'customer',
          'provider_enabled': true,
          'provider_status': 'active',
        });
        await ApiService.loadToken();
        await tester.pump();
        expect(find.text('Manage Store'), findsOneWidget);

        // Compact desktop (1024px) fits all nav options cleanly without overflow
        await tester.binding.setSurfaceSize(const Size(1024, 800));
        await tester.pump();
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Browse'), findsOneWidget);
        expect(find.text('Categories'), findsOneWidget);
        expect(find.text('Exchange Hubs'), findsOneWidget);
        expect(find.text('About Us'), findsOneWidget);
        expect(find.text('Contact'), findsOneWidget);
        expect(find.text('Manage Store'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'HomeRolesEntrySection & HomeSellCtaSection show Manage Store only for approved Provider',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1400, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // Customer
        SharedPreferences.setMockInitialValues({
          'auth_token': 'cust_jwt',
          'user_role': 'customer',
          'provider_enabled': false,
        });
        await ApiService.loadToken();

        await tester.pumpWidget(
          buildRoutedTestWidget(
            const SingleChildScrollView(
              child: Column(
                children: [HomeRolesEntrySection(), HomeSellCtaSection()],
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Manage Store'), findsNothing);
        expect(find.text('Become a Provider'), findsOneWidget);

        // Approved Provider
        SharedPreferences.setMockInitialValues({
          'auth_token': 'prov_jwt',
          'user_role': 'provider',
          'provider_enabled': true,
          'provider_status': 'active',
        });
        await ApiService.loadToken();
        await tester.pumpWidget(
          buildRoutedTestWidget(
            const SingleChildScrollView(
              child: Column(
                children: [HomeRolesEntrySection(), HomeSellCtaSection()],
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Manage Store'), findsOneWidget);
        expect(find.text('Manage Store →'), findsOneWidget);
      },
    );
  });
}

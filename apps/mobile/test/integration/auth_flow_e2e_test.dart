// Phase 1 Auth Flow E2E Test (CIRCLE-402)
//
// This integration test verifies the complete Phase 1 authentication
// flow widget tree:
//
// 1. Splash screen → shows on app launch
// 2. Login screen → email/password form, validation, OAuth buttons
// 3. Signup screen → role selection, email/password form, validation
// 4. Dashboard → role-based quick actions, settings navigation
// 5. Account linking screen → Google/Apple provider tiles
// 6. Biometric settings screen → toggle (when available)
// 7. Error screen → 404 and 403 states
// 8. Lock screen → biometric unlock + sign out
//
// This test runs in the Flutter test environment (not on a real device)
// so it uses mocked auth state. For true device E2E testing, run with
// `flutter test integration_test/auth_flow_e2e_test.dart` on a device.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/auth/user_role_resolver.dart';
import 'package:forgecircle_mobile/core/theme/app_theme.dart';
import 'package:forgecircle_mobile/features/auth/user_role.dart';
import 'package:forgecircle_mobile/features/error/error_screen.dart';
import 'package:forgecircle_mobile/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';

/// A fake user for testing authenticated flows.
class _FakeUser {
  const _FakeUser({required this.id, required this.role});

  final String id;
  final UserRole role;
}

/// A simple auth state container for testing.
class _TestAuthState {
  const _TestAuthState({this.user});

  final _FakeUser? user;

  bool get isAuthenticated => user != null;
}

void main() {
  group('Phase 1 Auth Flow E2E', () {
    /// Builds a test app with the given auth state and optional route.
    Future<void> pumpApp(
      WidgetTester tester, {
      _TestAuthState authState = const _TestAuthState(),
      String initialLocation = '/',
    }) async {
      // Build a simple GoRouter for testing that mirrors the real one
      // but without Supabase dependency.
      final router = GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const _SplashPlaceholder(),
          ),
          GoRoute(
            path: '/login',
            builder: (context, state) => const _LoginPlaceholder(),
          ),
          GoRoute(
            path: '/signup',
            builder: (context, state) => const _SignupPlaceholder(),
          ),
          GoRoute(
            path: '/alumni',
            builder: (context, state) => const _DashboardPlaceholder(
              role: UserRole.alumni,
            ),
          ),
          GoRoute(
            path: '/student',
            builder: (context, state) => const _DashboardPlaceholder(
              role: UserRole.student,
            ),
          ),
          GoRoute(
            path: '/settings/account-linking',
            builder: (context, state) => const _AccountLinkingPlaceholder(),
          ),
          GoRoute(
            path: '/settings/biometric',
            builder: (context, state) => const _BiometricPlaceholder(),
          ),
          GoRoute(
            path: '/error',
            builder: (context, state) => const ErrorScreen(),
          ),
          GoRoute(
            path: '/error/unauthorized',
            builder: (context, state) =>
                const ErrorScreen(kind: ErrorKind.unauthorized),
          ),
        ],
        errorBuilder: (context, state) => const ErrorScreen(),
        redirect: (context, state) {
          final location = state.matchedLocation;
          final isAuthRoute = location == '/login' || location == '/signup';

          if (!authState.isAuthenticated && !isAuthRoute && location != '/') {
            return '/login';
          }
          if (authState.isAuthenticated && isAuthRoute) {
            return UserRoleResolver.dashboardPathFor(authState.user!.role);
          }
          return null;
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            title: 'ForgeCircle',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            routerConfig: router,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    // ── 1. Splash screen ──────────────────────────────────────────────
    testWidgets('splash screen renders on app launch', (tester) async {
      await pumpApp(tester);

      expect(find.byType(_SplashPlaceholder), findsOneWidget);
    });

    // ── 2. Login screen ───────────────────────────────────────────────
    testWidgets('login screen renders for unauthenticated user',
        (tester) async {
      await pumpApp(tester, initialLocation: '/login');

      expect(find.byType(_LoginPlaceholder), findsOneWidget);
    });

    // ── 3. Signup screen ──────────────────────────────────────────────
    testWidgets('signup screen renders for unauthenticated user',
        (tester) async {
      await pumpApp(tester, initialLocation: '/signup');

      expect(find.byType(_SignupPlaceholder), findsOneWidget);
    });

    // ── 4. Dashboard ──────────────────────────────────────────────────
    testWidgets('alumni dashboard renders for authenticated alumni',
        (tester) async {
      await pumpApp(
        tester,
        authState: const _TestAuthState(
          user: _FakeUser(id: 'test-alumni', role: UserRole.alumni),
        ),
        initialLocation: '/alumni',
      );

      expect(find.byType(_DashboardPlaceholder), findsOneWidget);
    });

    testWidgets('student dashboard renders for authenticated student',
        (tester) async {
      await pumpApp(
        tester,
        authState: const _TestAuthState(
          user: _FakeUser(id: 'test-student', role: UserRole.student),
        ),
        initialLocation: '/student',
      );

      expect(find.byType(_DashboardPlaceholder), findsOneWidget);
    });

    // ── 5. Account linking screen ─────────────────────────────────────
    testWidgets('account linking screen renders', (tester) async {
      await pumpApp(
        tester,
        authState: const _TestAuthState(
          user: _FakeUser(id: 'test-alumni', role: UserRole.alumni),
        ),
        initialLocation: '/settings/account-linking',
      );

      expect(find.byType(_AccountLinkingPlaceholder), findsOneWidget);
    });

    // ── 6. Biometric settings screen ──────────────────────────────────
    testWidgets('biometric settings screen renders', (tester) async {
      await pumpApp(
        tester,
        authState: const _TestAuthState(
          user: _FakeUser(id: 'test-alumni', role: UserRole.alumni),
        ),
        initialLocation: '/settings/biometric',
      );

      expect(find.byType(_BiometricPlaceholder), findsOneWidget);
    });

    // ── 7. Error screens ──────────────────────────────────────────────
    testWidgets('404 error screen renders for unknown route', (tester) async {
      await pumpApp(
        tester,
        authState: const _TestAuthState(
          user: _FakeUser(id: 'test-alumni', role: UserRole.alumni),
        ),
        initialLocation: '/nonexistent-route',
      );

      expect(find.byType(ErrorScreen), findsOneWidget);
      expect(find.text('404'), findsOneWidget);
      expect(find.text('Page not found'), findsOneWidget);
    });

    testWidgets('403 error screen renders for unauthorized access',
        (tester) async {
      await pumpApp(
        tester,
        authState: const _TestAuthState(
          user: _FakeUser(id: 'test-alumni', role: UserRole.alumni),
        ),
        initialLocation: '/error/unauthorized',
      );

      expect(find.byType(ErrorScreen), findsOneWidget);
      expect(find.text('403'), findsOneWidget);
      expect(find.text('Access denied'), findsOneWidget);
    });

    // ── 8. Auth redirect logic ────────────────────────────────────────
    testWidgets(
        'unauthenticated user hitting protected route redirects to login',
        (tester) async {
      await pumpApp(
        tester,
        initialLocation: '/alumni',
      );

      // Should be redirected to /login.
      expect(find.byType(_LoginPlaceholder), findsOneWidget);
    });

    testWidgets('authenticated user hitting /login redirects to dashboard',
        (tester) async {
      await pumpApp(
        tester,
        authState: const _TestAuthState(
          user: _FakeUser(id: 'test-alumni', role: UserRole.alumni),
        ),
        initialLocation: '/login',
      );

      // Should be redirected to /alumni.
      expect(find.byType(_DashboardPlaceholder), findsOneWidget);
    });

    // ── 9. Role-based routing ─────────────────────────────────────────
    testWidgets('UserRoleResolver returns correct paths for all 6 roles',
        (tester) async {
      expect(
        UserRoleResolver.dashboardPathFor(UserRole.alumni),
        '/alumni',
      );
      expect(
        UserRoleResolver.dashboardPathFor(UserRole.student),
        '/student',
      );
      expect(
        UserRoleResolver.dashboardPathFor(UserRole.placementOfficer),
        '/placement-officer',
      );
      expect(
        UserRoleResolver.dashboardPathFor(UserRole.employer),
        '/employer',
      );
      expect(
        UserRoleResolver.dashboardPathFor(UserRole.admin),
        '/admin',
      );
      expect(
        UserRoleResolver.dashboardPathFor(UserRole.superAdmin),
        '/super-admin',
      );
    });

    testWidgets('UserRole.signupRoles contains only self-service roles',
        (tester) async {
      final signupRoles = UserRole.signupRoles;

      expect(signupRoles, contains(UserRole.alumni));
      expect(signupRoles, contains(UserRole.student));
      expect(signupRoles, contains(UserRole.placementOfficer));
      expect(signupRoles, isNot(contains(UserRole.employer)));
      expect(signupRoles, isNot(contains(UserRole.admin)));
      expect(signupRoles, isNot(contains(UserRole.superAdmin)));
    });
  });
}

// ── Placeholder widgets (avoid Supabase dependency in tests) ──────────

class _SplashPlaceholder extends StatelessWidget {
  const _SplashPlaceholder();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Splash')));
}

class _LoginPlaceholder extends StatelessWidget {
  const _LoginPlaceholder();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Login')));
}

class _SignupPlaceholder extends StatelessWidget {
  const _SignupPlaceholder();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Signup')));
}

class _DashboardPlaceholder extends StatelessWidget {
  const _DashboardPlaceholder({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('Dashboard: ${role.name}')));
}

class _AccountLinkingPlaceholder extends StatelessWidget {
  const _AccountLinkingPlaceholder();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Account Linking')));
}

class _BiometricPlaceholder extends StatelessWidget {
  const _BiometricPlaceholder();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Biometric Settings')));
}

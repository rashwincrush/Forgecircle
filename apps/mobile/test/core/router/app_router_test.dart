import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/auth/auth_provider.dart';
import 'package:forgecircle_mobile/core/auth/auth_state.dart';
import 'package:forgecircle_mobile/core/router/app_router.dart';
import 'package:forgecircle_mobile/features/auth/login_screen.dart';
import 'package:forgecircle_mobile/features/auth/user_role.dart';
import 'package:forgecircle_mobile/features/dashboard/dashboard_screen.dart';
import 'package:forgecircle_mobile/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Minimal fake [User] for role-based redirect tests.
// ignore: avoid_implementing_value_types
class _FakeUser implements User {
  _FakeUser(this._metadata, {String email = 'test@example.com'})
      : _email = email;

  final Map<String, dynamic> _metadata;
  final String _email;

  @override
  Map<String, dynamic> get userMetadata => _metadata;

  @override
  String? get email => _email;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('appRouterProvider role-based redirects', () {
    Future<ProviderContainer> setupContainer(
      AppAuthState authState,
    ) async {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(authState),
          ),
        ],
      );
      return container;
    }

    Future<void> pumpAndNavigate(
      WidgetTester tester,
      ProviderContainer container,
      String targetPath,
    ) async {
      late GoRouter router;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              router = ref.watch(appRouterProvider);
              return MaterialApp.router(
                routerConfig: router,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
              );
            },
          ),
        ),
      );
      // Let the stream emit and the router rebuild with the auth state.
      await tester.pump(const Duration(milliseconds: 50));
      // Navigate to the target path.
      router.go(targetPath);
      // Pump frames to let the redirect + navigation settle. Use pump
      // (not pumpAndSettle) because the / route has a CircularProgressIndicator
      // that never settles.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('unauthenticated user hitting /alumni → /login',
        (tester) async {
      final container = await setupContainer(const AuthUnauthenticated());
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/alumni');

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('alumni user hitting /login → /alumni', (tester) async {
      final container = await setupContainer(
        AuthAuthenticated(_FakeUser({'role': 'alumni'})),
      );
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/login');

      final dashboards = find.byType(DashboardScreen);
      expect(dashboards, findsOneWidget);
      expect(tester.widget<DashboardScreen>(dashboards).role, UserRole.alumni);
    });

    testWidgets('student user hitting /login → /student', (tester) async {
      final container = await setupContainer(
        AuthAuthenticated(_FakeUser({'role': 'student'})),
      );
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/login');

      final dashboards = find.byType(DashboardScreen);
      expect(dashboards, findsOneWidget);
      expect(tester.widget<DashboardScreen>(dashboards).role, UserRole.student);
    });

    testWidgets(
        'alumni user hitting /student (cross-role) → redirected to /alumni',
        (tester) async {
      final container = await setupContainer(
        AuthAuthenticated(_FakeUser({'role': 'alumni'})),
      );
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/student');

      final dashboards = find.byType(DashboardScreen);
      expect(dashboards, findsOneWidget);
      expect(tester.widget<DashboardScreen>(dashboards).role, UserRole.alumni);
    });

    testWidgets(
        'student user hitting /placement-officer (cross-role) → redirected to /student',
        (tester) async {
      final container = await setupContainer(
        AuthAuthenticated(_FakeUser({'role': 'student'})),
      );
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/placement-officer');

      final dashboards = find.byType(DashboardScreen);
      expect(dashboards, findsOneWidget);
      expect(tester.widget<DashboardScreen>(dashboards).role, UserRole.student);
    });

    testWidgets('placement_officer user hitting /login → /placement-officer',
        (tester) async {
      final container = await setupContainer(
        AuthAuthenticated(_FakeUser({'role': 'placement_officer'})),
      );
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/login');

      final dashboards = find.byType(DashboardScreen);
      expect(dashboards, findsOneWidget);
      expect(
        tester.widget<DashboardScreen>(dashboards).role,
        UserRole.placementOfficer,
      );
    });

    testWidgets('employer user hitting /login → /employer', (tester) async {
      final container = await setupContainer(
        AuthAuthenticated(_FakeUser({'role': 'employer'})),
      );
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/login');

      final dashboards = find.byType(DashboardScreen);
      expect(dashboards, findsOneWidget);
      expect(
        tester.widget<DashboardScreen>(dashboards).role,
        UserRole.employer,
      );
    });

    testWidgets('admin user hitting /login → /admin', (tester) async {
      final container = await setupContainer(
        AuthAuthenticated(_FakeUser({'role': 'admin'})),
      );
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/login');

      final dashboards = find.byType(DashboardScreen);
      expect(dashboards, findsOneWidget);
      expect(
        tester.widget<DashboardScreen>(dashboards).role,
        UserRole.admin,
      );
    });

    testWidgets('super_admin user hitting /login → /super-admin',
        (tester) async {
      final container = await setupContainer(
        AuthAuthenticated(_FakeUser({'role': 'super_admin'})),
      );
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/login');

      final dashboards = find.byType(DashboardScreen);
      expect(dashboards, findsOneWidget);
      expect(
        tester.widget<DashboardScreen>(dashboards).role,
        UserRole.superAdmin,
      );
    });

    testWidgets(
        'employer user hitting /admin (cross-role) → redirected to /employer',
        (tester) async {
      final container = await setupContainer(
        AuthAuthenticated(_FakeUser({'role': 'employer'})),
      );
      addTearDown(container.dispose);

      await pumpAndNavigate(tester, container, '/admin');

      final dashboards = find.byType(DashboardScreen);
      expect(dashboards, findsOneWidget);
      expect(
        tester.widget<DashboardScreen>(dashboards).role,
        UserRole.employer,
      );
    });
  });
}

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/auth/user_role.dart';
import 'package:forgecircle_mobile/features/dashboard/dashboard_stats_repository.dart';
import 'package:forgecircle_mobile/features/dashboard/role_dashboard_content.dart';
import 'package:forgecircle_mobile/l10n/generated/app_localizations.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpContent(
    WidgetTester tester, {
    required UserRole role,
    required Color accent,
  }) async {
    final container = ProviderContainer(
      overrides: [
        dashboardStatsRepositoryProvider.overrideWith(
          (ref) => DashboardStatsRepository(db),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: Scaffold(
            body: RoleDashboardContent(role: role, accent: accent),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  group('RoleDashboardContent — Alumni', () {
    testWidgets('shows network section with connections', (tester) async {
      await pumpContent(
        tester,
        role: UserRole.alumni,
        accent: const Color(0xFF14B8A6),
      );

      expect(find.text('Your Network'), findsOneWidget);
      expect(find.text('Connections'), findsOneWidget);
      expect(find.text('Groups joined'), findsOneWidget);
      expect(find.text('Available mentors'), findsOneWidget);
    });

    testWidgets('shows upcoming events section', (tester) async {
      await pumpContent(
        tester,
        role: UserRole.alumni,
        accent: const Color(0xFF14B8A6),
      );

      expect(find.text('Upcoming Events'), findsOneWidget);
    });
  });

  group('RoleDashboardContent — Student', () {
    testWidgets('shows opportunities section', (tester) async {
      await pumpContent(
        tester,
        role: UserRole.student,
        accent: const Color(0xFF3B82F6),
      );

      expect(find.text('Opportunities'), findsOneWidget);
      expect(find.text('Open jobs'), findsOneWidget);
      expect(find.text('Mentors available'), findsOneWidget);
    });

    testWidgets('shows applications section', (tester) async {
      await pumpContent(
        tester,
        role: UserRole.student,
        accent: const Color(0xFF3B82F6),
      );

      expect(find.text('Your Applications'), findsOneWidget);
    });
  });

  group('RoleDashboardContent — Placement Officer', () {
    testWidgets('shows job postings section', (tester) async {
      await pumpContent(
        tester,
        role: UserRole.placementOfficer,
        accent: const Color(0xFFF59E0B),
      );

      expect(find.text('Job Postings'), findsOneWidget);
      expect(find.text('Active jobs'), findsOneWidget);
      expect(find.text('Total applications'), findsOneWidget);
    });

    testWidgets('shows analytics section', (tester) async {
      await pumpContent(
        tester,
        role: UserRole.placementOfficer,
        accent: const Color(0xFFF59E0B),
      );

      expect(find.text('Analytics'), findsOneWidget);
    });
  });

  group('RoleDashboardContent — Employer', () {
    testWidgets('shows job postings and company sections', (tester) async {
      await pumpContent(
        tester,
        role: UserRole.employer,
        accent: const Color(0xFF8B5CF6),
      );

      expect(find.text('Your Job Postings'), findsOneWidget);
      expect(find.text('Company'), findsOneWidget);
    });
  });

  group('RoleDashboardContent — Admin', () {
    testWidgets('shows platform overview and moderation', (tester) async {
      await pumpContent(
        tester,
        role: UserRole.admin,
        accent: const Color(0xFFEF4444),
      );

      expect(find.text('Platform Overview'), findsOneWidget);
      expect(find.text('Total jobs'), findsOneWidget);
      expect(find.text('Total events'), findsOneWidget);
      expect(find.text('Active groups'), findsOneWidget);
      expect(find.text('Active mentors'), findsOneWidget);
      expect(find.text('Moderation'), findsOneWidget);
    });
  });

  group('RoleDashboardContent — Super Admin', () {
    testWidgets('shows system overview and audit log', (tester) async {
      await pumpContent(
        tester,
        role: UserRole.superAdmin,
        accent: const Color(0xFFDC2626),
      );

      expect(find.text('System Overview'), findsOneWidget);
      expect(find.text('Total groups'), findsOneWidget);
      expect(find.text('Unread notifications'), findsOneWidget);
      expect(find.text('Audit Log'), findsOneWidget);
    });
  });

  group('RoleDashboardContent — empty state', () {
    testWidgets('alumni sees no upcoming events message when empty',
        (tester) async {
      await pumpContent(
        tester,
        role: UserRole.alumni,
        accent: const Color(0xFF14B8A6),
      );

      expect(find.text('No upcoming events'), findsOneWidget);
    });

    testWidgets('student sees no applications message when empty',
        (tester) async {
      await pumpContent(
        tester,
        role: UserRole.student,
        accent: const Color(0xFF3B82F6),
      );

      expect(find.text('No applications yet'), findsOneWidget);
    });
  });
}

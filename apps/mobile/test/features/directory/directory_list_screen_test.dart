import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/directory/directory_list_screen.dart';
import 'package:forgecircle_mobile/features/directory/profile_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A fake [ProfileRepository] that returns canned responses for testing.
///
/// Allows controlling [fetchPage] and [fetchById] results without needing
/// a real database connection. The [db] and [supabase] parameters are
/// required by the superclass constructor but are not used since all
/// methods are overridden.
class _FakeProfileRepository extends ProfileRepository {
  _FakeProfileRepository({
    required super.db,
    required super.supabase,
    this.fetchPageResult,
    this.fetchPageError,
    this.hangFetchPage = false,
  });

  final ProfilePage? fetchPageResult;
  final Exception? fetchPageError;
  final bool hangFetchPage;

  @override
  Future<ProfilePage> fetchPage({
    required DirectoryFilter filter,
    int offset = 0,
    int limit = ProfileRepository.pageSize,
  }) async {
    if (hangFetchPage) {
      // Never completes — simulates a long-running fetch so the widget
      // stays in its loading state for the duration of the test.
      return Completer<ProfilePage>().future;
    }
    if (fetchPageError != null) throw fetchPageError!;
    return fetchPageResult ??
        const ProfilePage(profiles: [], hasMore: false, nextOffset: 0);
  }

  @override
  Future<Profile?> fetchById(String id) async => null;

  @override
  Future<int> syncProfiles({int limit = 100, int offset = 0}) async => 0;
}

/// Builds a [Profile] with sensible defaults for tests.
Profile _makeProfile({
  required String id,
  required String email,
  String? fullName,
  String? currentPosition,
  String? currentCompany,
  String? location,
  bool isVerified = false,
  bool isMentor = false,
  String? accountType,
  int? graduationYear,
}) {
  return Profile(
    version: 1,
    syncStatus: 'synced',
    id: id,
    email: email,
    fullName: fullName,
    currentPosition: currentPosition,
    currentCompany: currentCompany,
    location: location,
    isVerified: isVerified,
    isMentor: isMentor,
    mentorStatus: 'pending',
    accountType: accountType,
    graduationYear: graduationYear,
  );
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  /// Pumps the [DirectoryListScreen] inside a [ProviderScope] that overrides
  /// [profileRepositoryProvider] with [repo].
  Future<void> pumpScreen(
    WidgetTester tester,
    ProfileRepository repo, {
    GoRouter? router,
  }) async {
    final container = ProviderContainer(
      overrides: [profileRepositoryProvider.overrideWith((ref) => repo)],
    );
    addTearDown(container.dispose);

    if (router != null) {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
    } else {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: DirectoryListScreen()),
        ),
      );
    }
  }

  group('DirectoryListScreen — loading state', () {
    testWidgets('renders CircularProgressIndicator while data is loading',
        (tester) async {
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        hangFetchPage: true,
      );

      await pumpScreen(tester, repo);
      // Only pump one frame — the fetch never completes so pumpAndSettle
      // would hang. The first frame should show the loading indicator.
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Directory'), findsOneWidget);
    });
  });

  group('DirectoryListScreen — loaded state', () {
    testWidgets('renders directory list items when data is loaded',
        (tester) async {
      final profiles = [
        _makeProfile(
          id: 'p1',
          email: 'alice@test.com',
          fullName: 'Alice Anderson',
          currentPosition: 'Engineer',
          currentCompany: 'Google',
          isVerified: true,
        ),
        _makeProfile(
          id: 'p2',
          email: 'bob@test.com',
          fullName: 'Bob Brown',
          isMentor: true,
        ),
      ];
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchPageResult: ProfilePage(
          profiles: profiles,
          hasMore: false,
          nextOffset: 2,
        ),
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      // Both profile names should be rendered.
      expect(find.text('Alice Anderson'), findsOneWidget);
      expect(find.text('Bob Brown'), findsOneWidget);
      // Subtitle for Alice: "Engineer at Google".
      expect(find.text('Engineer at Google'), findsOneWidget);
      // Verified and mentor icons should be present.
      expect(find.byIcon(Icons.verified), findsOneWidget);
      expect(find.byIcon(Icons.school), findsOneWidget);
    });

    testWidgets('renders app bar title and search field', (tester) async {
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('Directory'), findsOneWidget);
      expect(find.byIcon(Icons.filter_list), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(
        find.text('Search by name, company, role...'),
        findsOneWidget,
      );
    });
  });

  group('DirectoryListScreen — empty state', () {
    testWidgets('renders empty state message when no profiles', (tester) async {
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchPageResult: const ProfilePage(
          profiles: [],
          hasMore: false,
          nextOffset: 0,
        ),
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('No profiles yet'), findsOneWidget);
      expect(
        find.text('Pull down to refresh and sync from server'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.people_outline), findsOneWidget);
    });
  });

  group('DirectoryListScreen — error state', () {
    testWidgets('renders error message and retry button when fetch fails',
        (tester) async {
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchPageError: Exception('Network error'),
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('Failed to load directory'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('DirectoryListScreen — navigation', () {
    testWidgets('tapping a profile navigates to the detail screen',
        (tester) async {
      final profiles = [
        _makeProfile(
          id: 'p1',
          email: 'alice@test.com',
          fullName: 'Alice Anderson',
        ),
      ];
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchPageResult: ProfilePage(
          profiles: profiles,
          hasMore: false,
          nextOffset: 1,
        ),
      );

      final router = GoRouter(
        initialLocation: '/directory',
        routes: [
          GoRoute(
            path: '/directory',
            builder: (context, state) => const DirectoryListScreen(),
          ),
          GoRoute(
            path: '/directory/:id',
            builder: (context, state) => Scaffold(
              body: Text('Detail: ${state.pathParameters['id']}'),
            ),
          ),
        ],
      );

      await pumpScreen(tester, repo, router: router);
      await tester.pumpAndSettle();

      // Tap the profile list tile.
      await tester.tap(find.text('Alice Anderson'));
      await tester.pumpAndSettle();

      // Should navigate to the detail screen.
      expect(find.text('Detail: p1'), findsOneWidget);
    });
  });
}

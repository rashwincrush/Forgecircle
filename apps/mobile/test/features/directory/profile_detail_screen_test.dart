import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/directory/profile_detail_screen.dart';
import 'package:forgecircle_mobile/features/directory/profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A fake [ProfileRepository] that returns canned responses for testing.
///
/// Allows controlling [fetchById] and [fetchPage] results without needing
/// a real database connection. The [db] and [supabase] parameters are
/// required by the superclass constructor but are not used since all
/// methods are overridden.
class _FakeProfileRepository extends ProfileRepository {
  _FakeProfileRepository({
    required super.db,
    required super.supabase,
    this.fetchByIdResult,
    this.fetchByIdError,
    this.hangFetchById = false,
  });

  final Profile? fetchByIdResult;
  final Exception? fetchByIdError;
  final bool hangFetchById;

  @override
  Future<Profile?> fetchById(String id) async {
    if (hangFetchById) {
      // Never completes — simulates a long-running fetch so the widget
      // stays in its loading state for the duration of the test.
      return Completer<Profile?>().future;
    }
    if (fetchByIdError != null) throw fetchByIdError!;
    return fetchByIdResult;
  }

  @override
  Future<ProfilePage> fetchPage({
    required DirectoryFilter filter,
    int offset = 0,
    int limit = ProfileRepository.pageSize,
  }) async {
    return const ProfilePage(profiles: [], hasMore: false, nextOffset: 0);
  }

  @override
  Future<int> syncProfiles({int limit = 100, int offset = 0}) async => 0;
}

/// Builds a [Profile] with sensible defaults for tests.
Profile _makeProfile({
  required String id,
  required String email,
  String? fullName,
  String? firstName,
  String? lastName,
  String? currentPosition,
  String? currentCompany,
  String? location,
  String? bio,
  String? degree,
  String? major,
  String? department,
  int? graduationYear,
  String? skills,
  String? linkedinUrl,
  String? websiteUrl,
  bool isVerified = false,
  bool isMentor = false,
  String? mentorTopics,
  String mentorStatus = 'pending',
  String? accountType,
}) {
  return Profile(
    version: 1,
    syncStatus: 'synced',
    id: id,
    email: email,
    fullName: fullName,
    firstName: firstName,
    lastName: lastName,
    currentPosition: currentPosition,
    currentCompany: currentCompany,
    location: location,
    bio: bio,
    degree: degree,
    major: major,
    department: department,
    graduationYear: graduationYear,
    skills: skills,
    linkedinUrl: linkedinUrl,
    websiteUrl: websiteUrl,
    isVerified: isVerified,
    isMentor: isMentor,
    mentorTopics: mentorTopics,
    mentorStatus: mentorStatus,
    accountType: accountType,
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

  /// Pumps the [ProfileDetailScreen] for [profileId] inside a [ProviderScope]
  /// that overrides [profileRepositoryProvider] with [repo].
  Future<void> pumpScreen(
    WidgetTester tester,
    ProfileRepository repo, {
    String profileId = 'p1',
  }) async {
    final container = ProviderContainer(
      overrides: [profileRepositoryProvider.overrideWith((ref) => repo)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: ProfileDetailScreen(profileId: profileId),
        ),
      ),
    );
  }

  group('ProfileDetailScreen — loading state', () {
    testWidgets('renders CircularProgressIndicator while data is loading',
        (tester) async {
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        hangFetchById: true,
      );

      await pumpScreen(tester, repo);
      // Only pump one frame — the fetch never completes so pumpAndSettle
      // would hang. The first frame should show the loading indicator.
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });
  });

  group('ProfileDetailScreen — error state', () {
    testWidgets('renders error message and retry button when fetch fails',
        (tester) async {
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdError: Exception('Database error'),
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('renders "Profile not found" when fetchById returns null',
        (tester) async {
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('Profile not found'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('ProfileDetailScreen — loaded state', () {
    testWidgets('renders profile name and headline when data is loaded',
        (tester) async {
      final profile = _makeProfile(
        id: 'p1',
        email: 'alice@test.com',
        fullName: 'Alice Anderson',
        currentPosition: 'Senior Engineer',
        currentCompany: 'Google',
        location: 'San Francisco, CA',
        accountType: 'alumni',
      );
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdResult: profile,
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      // AppBar title.
      expect(find.text('Profile'), findsOneWidget);
      // Name in the header.
      expect(find.text('Alice Anderson'), findsOneWidget);
      // Headline: "Senior Engineer at Google".
      expect(find.text('Senior Engineer at Google'), findsOneWidget);
      // Location.
      expect(find.text('San Francisco, CA'), findsOneWidget);
      // Share button appears when profile is loaded.
      expect(find.byIcon(Icons.share_outlined), findsOneWidget);
    });

    testWidgets('renders verified badge for verified profiles',
        (tester) async {
      final profile = _makeProfile(
        id: 'p1',
        email: 'alice@test.com',
        fullName: 'Alice Anderson',
        isVerified: true,
      );
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdResult: profile,
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.verified), findsOneWidget);
    });

    testWidgets('renders About section with bio', (tester) async {
      final profile = _makeProfile(
        id: 'p1',
        email: 'alice@test.com',
        fullName: 'Alice Anderson',
        bio: 'Passionate engineer and lifelong learner.',
      );
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdResult: profile,
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('About'), findsOneWidget);
      expect(
        find.text('Passionate engineer and lifelong learner.'),
        findsOneWidget,
      );
    });

    testWidgets('renders Career section with position and company',
        (tester) async {
      final profile = _makeProfile(
        id: 'p1',
        email: 'alice@test.com',
        fullName: 'Alice Anderson',
        currentPosition: 'Senior Engineer',
        currentCompany: 'Google',
        skills: 'Flutter, Dart',
      );
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdResult: profile,
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('Career'), findsOneWidget);
      expect(find.text('Position'), findsOneWidget);
      expect(find.text('Senior Engineer'), findsOneWidget);
      expect(find.text('Company'), findsOneWidget);
      expect(find.text('Google'), findsOneWidget);
      expect(find.text('Skills'), findsOneWidget);
      expect(find.text('Flutter, Dart'), findsOneWidget);
    });

    testWidgets('renders Education section with degree and graduation year',
        (tester) async {
      final profile = _makeProfile(
        id: 'p1',
        email: 'alice@test.com',
        fullName: 'Alice Anderson',
        degree: 'B.Tech',
        major: 'Computer Science',
        department: 'Engineering',
        graduationYear: 2020,
      );
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdResult: profile,
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('Education'), findsOneWidget);
      expect(find.text('Degree'), findsOneWidget);
      expect(find.text('B.Tech'), findsOneWidget);
      expect(find.text('Major'), findsOneWidget);
      expect(find.text('Computer Science'), findsOneWidget);
      expect(find.text('Graduation Year'), findsOneWidget);
      expect(find.text('2020'), findsOneWidget);
      // Class of chip in the header.
      expect(find.text('Class of 2020'), findsOneWidget);
    });

    testWidgets('renders Contact section with email and links',
        (tester) async {
      final profile = _makeProfile(
        id: 'p1',
        email: 'alice@test.com',
        fullName: 'Alice Anderson',
        linkedinUrl: 'https://linkedin.com/in/alice',
        websiteUrl: 'https://alice.dev',
      );
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdResult: profile,
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('Contact'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('alice@test.com'), findsOneWidget);
      expect(find.text('LinkedIn'), findsOneWidget);
      expect(find.text('https://linkedin.com/in/alice'), findsOneWidget);
      expect(find.text('Website'), findsOneWidget);
      expect(find.text('https://alice.dev'), findsOneWidget);
    });

    testWidgets('renders Mentorship section for mentors', (tester) async {
      final profile = _makeProfile(
        id: 'p1',
        email: 'alice@test.com',
        fullName: 'Alice Anderson',
        isMentor: true,
        mentorStatus: 'active',
        mentorTopics: 'Career guidance, Resume review',
      );
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdResult: profile,
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('Mentorship'), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
      expect(find.text('active'), findsOneWidget);
      expect(find.text('Topics'), findsOneWidget);
      expect(find.text('Career guidance, Resume review'), findsOneWidget);
      // Mentor chip in the header.
      expect(find.text('Mentor'), findsOneWidget);
    });

    testWidgets('does not render Mentorship section for non-mentors',
        (tester) async {
      final profile = _makeProfile(
        id: 'p1',
        email: 'alice@test.com',
        fullName: 'Alice Anderson',
      );
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdResult: profile,
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('Mentorship'), findsNothing);
    });

    testWidgets('falls back to email when name is empty', (tester) async {
      final profile = _makeProfile(
        id: 'p1',
        email: 'noname@test.com',
      );
      final repo = _FakeProfileRepository(
        db: db,
        supabase: SupabaseClient('https://placeholder.supabase.co', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        fetchByIdResult: profile,
      );

      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      // Email appears both as the display name in the header and in the
      // Contact section.
      expect(find.text('noname@test.com'), findsNWidgets(2));
    });
  });
}

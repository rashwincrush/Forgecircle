import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/directory/profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late ProfileRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    // Use a SupabaseClient with a placeholder URL — sync calls will fail
    // and return 0, which is fine for these cache-only tests.
    repo = ProfileRepository(
      db: db,
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('ProfileRepository.fetchPage', () {
    test('returns empty page when no profiles', () async {
      final page = await repo.fetchPage(
        filter: const DirectoryFilter(),
      );

      expect(page.profiles, isEmpty);
      expect(page.hasMore, isFalse);
      expect(page.nextOffset, 0);
    });

    test('returns profiles ordered by full name', () async {
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
      );
      await _insertProfile(db, id: 'p2', email: 'b@test.com', fullName: 'Bob');
      await _insertProfile(
        db,
        id: 'p3',
        email: 'c@test.com',
        fullName: 'Carol',
      );

      final page = await repo.fetchPage(
        filter: const DirectoryFilter(),
      );

      expect(page.profiles.length, 3);
      expect(page.profiles[0].fullName, 'Alice');
      expect(page.profiles[1].fullName, 'Bob');
      expect(page.profiles[2].fullName, 'Carol');
    });

    test('paginates correctly with limit', () async {
      for (var i = 0; i < 5; i++) {
        await _insertProfile(
          db,
          id: 'p$i',
          email: 'p$i@test.com',
          fullName: 'Person $i',
        );
      }

      final page1 = await repo.fetchPage(
        filter: const DirectoryFilter(),
        limit: 2,
      );
      expect(page1.profiles.length, 2);
      expect(page1.hasMore, isTrue);
      expect(page1.nextOffset, 2);

      final page2 = await repo.fetchPage(
        filter: const DirectoryFilter(),
        offset: 2,
        limit: 2,
      );
      expect(page2.profiles.length, 2);
      expect(page2.hasMore, isTrue);
      expect(page2.nextOffset, 4);

      final page3 = await repo.fetchPage(
        filter: const DirectoryFilter(),
        offset: 4,
        limit: 2,
      );
      expect(page3.profiles.length, 1);
      expect(page3.hasMore, isFalse);
      expect(page3.nextOffset, 5);
    });

    test('filters by search query on full name', () async {
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
      );
      await _insertProfile(db, id: 'p2', email: 'b@test.com', fullName: 'Bob');
      await _insertProfile(
        db,
        id: 'p3',
        email: 'c@test.com',
        fullName: 'Carol',
      );

      final page = await repo.fetchPage(
        filter: const DirectoryFilter(searchQuery: 'ali'),
      );

      expect(page.profiles.length, 1);
      expect(page.profiles[0].fullName, 'Alice');
    });

    test('filters by search query on company', () async {
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
        currentCompany: 'Google',
      );
      await _insertProfile(
        db,
        id: 'p2',
        email: 'b@test.com',
        fullName: 'Bob',
        currentCompany: 'Microsoft',
      );

      final page = await repo.fetchPage(
        filter: const DirectoryFilter(searchQuery: 'google'),
      );

      expect(page.profiles.length, 1);
      expect(page.profiles[0].fullName, 'Alice');
    });

    test('filters by role', () async {
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
        accountType: 'alumni',
      );
      await _insertProfile(
        db,
        id: 'p2',
        email: 'b@test.com',
        fullName: 'Bob',
        accountType: 'student',
      );

      final page = await repo.fetchPage(
        filter: const DirectoryFilter(role: 'student'),
      );

      expect(page.profiles.length, 1);
      expect(page.profiles[0].fullName, 'Bob');
    });

    test('filters by mentor only', () async {
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
        isMentor: true,
      );
      await _insertProfile(
        db,
        id: 'p2',
        email: 'b@test.com',
        fullName: 'Bob',
        isMentor: false,
      );

      final page = await repo.fetchPage(
        filter: const DirectoryFilter(isMentorOnly: true),
      );

      expect(page.profiles.length, 1);
      expect(page.profiles[0].fullName, 'Alice');
    });

    test('filters by verified only', () async {
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
        isVerified: true,
      );
      await _insertProfile(
        db,
        id: 'p2',
        email: 'b@test.com',
        fullName: 'Bob',
        isVerified: false,
      );

      final page = await repo.fetchPage(
        filter: const DirectoryFilter(isVerifiedOnly: true),
      );

      expect(page.profiles.length, 1);
      expect(page.profiles[0].fullName, 'Alice');
    });

    test('excludes soft-deleted profiles', () async {
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
      );
      await _insertProfile(
        db,
        id: 'p2',
        email: 'b@test.com',
        fullName: 'Bob',
        deletedAt: DateTime.now(),
      );

      final page = await repo.fetchPage(
        filter: const DirectoryFilter(),
      );

      expect(page.profiles.length, 1);
      expect(page.profiles[0].fullName, 'Alice');
    });
  });

  group('ProfileRepository.fetchById', () {
    test('returns profile by id', () async {
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
        bio: 'Software engineer',
      );

      final profile = await repo.fetchById('p1');

      expect(profile, isNotNull);
      expect(profile!.fullName, 'Alice');
      expect(profile.bio, 'Software engineer');
    });

    test('returns null for non-existent id', () async {
      final profile = await repo.fetchById('nonexistent');

      expect(profile, isNull);
    });

    test('returns null for soft-deleted profile', () async {
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
        deletedAt: DateTime.now(),
      );

      final profile = await repo.fetchById('p1');

      expect(profile, isNull);
    });
  });

  group('DirectoryFilter', () {
    test('isEmpty returns true when no filters active', () {
      const filter = DirectoryFilter();
      expect(filter.isEmpty, isTrue);
    });

    test('isEmpty returns false when search query is set', () {
      const filter = DirectoryFilter(searchQuery: 'test');
      expect(filter.isEmpty, isFalse);
    });

    test('isEmpty returns false when role is set', () {
      const filter = DirectoryFilter(role: 'alumni');
      expect(filter.isEmpty, isFalse);
    });

    test('isEmpty returns false when isMentorOnly is true', () {
      const filter = DirectoryFilter(isMentorOnly: true);
      expect(filter.isEmpty, isFalse);
    });

    test('copyWith preserves unchanged values', () {
      const filter = DirectoryFilter(searchQuery: 'test', role: 'alumni');
      final updated = filter.copyWith(isMentorOnly: true);

      expect(updated.searchQuery, 'test');
      expect(updated.role, 'alumni');
      expect(updated.isMentorOnly, isTrue);
    });
  });
}

Future<void> _insertProfile(
  AppDatabase db, {
  required String id,
  required String email,
  String? fullName,
  String? currentCompany,
  String? currentPosition,
  String? location,
  String? bio,
  String? accountType,
  bool? isMentor,
  bool? isVerified,
  int? graduationYear,
  DateTime? deletedAt,
}) async {
  await db.into(db.profiles).insert(
        ProfilesCompanion.insert(
          id: id,
          email: email,
          fullName: Value(fullName),
          currentCompany: Value(currentCompany),
          currentPosition: Value(currentPosition),
          location: Value(location),
          bio: Value(bio),
          accountType: Value(accountType),
          isMentor: Value(isMentor ?? false),
          isVerified: Value(isVerified ?? false),
          graduationYear: Value(graduationYear),
          deletedAt: Value(deletedAt),
        ),
      );
}

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/profile/own_profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late OwnProfileRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = OwnProfileRepository(
      db: db,
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
    );
  });

  tearDown(() async {
    await db.close();
  });

  // These tests verify the local cache behavior. The Supabase sync
  // and update methods will fail gracefully (return null/0) because
  // the placeholder Supabase client has no auth session.

  group('OwnProfileRepository.fetchOwnProfile', () {
    test('returns null when no authenticated user', () async {
      // No auth session, so currentUserId is null.
      final profile = await repo.fetchOwnProfile();

      expect(profile, isNull);
    });

    test('returns null when user ID not in cache', () async {
      // Even with a profile in the DB, fetchOwnProfile returns null
      // because currentUserId is null (no auth session).
      await _insertProfile(
        db,
        id: 'p1',
        email: 'a@test.com',
        fullName: 'Alice',
      );

      final profile = await repo.fetchOwnProfile();

      expect(profile, isNull);
    });
  });

  group('OwnProfileRepository.syncOwnProfile', () {
    test('returns null when no authenticated user', () async {
      final profile = await repo.syncOwnProfile();

      expect(profile, isNull);
    });
  });

  group('OwnProfileRepository.updateOwnProfile', () {
    test('returns null when no authenticated user', () async {
      final profile = await repo.updateOwnProfile(
        firstName: 'Test',
        bio: 'New bio',
      );

      expect(profile, isNull);
    });
  });

  group('OwnProfileRepository.uploadAvatar', () {
    test('returns null when no authenticated user', () async {
      final url = await repo.uploadAvatar(
        filePath: '/tmp/test.jpg',
        fileName: 'test.jpg',
      );

      expect(url, isNull);
    });
  });

  group('OwnProfileRepository currentUserId', () {
    test('returns null when no auth session', () {
      expect(repo.currentUserId, isNull);
    });

    test('returns null for currentUserEmail when no auth session', () {
      expect(repo.currentUserEmail, isNull);
    });
  });

  // The following test verifies the Drift cache directly, bypassing
  // the auth-gated repository methods. This confirms the underlying
  // cache mechanism works correctly.
  group('Drift cache (direct)', () {
    test('profile can be inserted and retrieved from cache', () async {
      await _insertProfile(
        db,
        id: 'test-user',
        email: 'test@test.com',
        fullName: 'Test User',
        bio: 'A test user',
      );

      final query = db.select(db.profiles)
        ..where((u) => u.id.equals('test-user'));
      final profile = await query.getSingle();

      expect(profile.fullName, 'Test User');
      expect(profile.bio, 'A test user');
      expect(profile.email, 'test@test.com');
    });

    test('profile can be updated in cache', () async {
      await _insertProfile(
        db,
        id: 'test-user',
        email: 'test@test.com',
        fullName: 'Test User',
      );

      await (db.update(db.profiles)..where((u) => u.id.equals('test-user')))
          .write(
        const ProfilesCompanion(
          bio: Value('Updated bio'),
          location: Value('New York'),
        ),
      );

      final query = db.select(db.profiles)
        ..where((u) => u.id.equals('test-user'));
      final profile = await query.getSingle();

      expect(profile.bio, 'Updated bio');
      expect(profile.location, 'New York');
    });

    test('profile soft-delete excludes from queries', () async {
      await _insertProfile(
        db,
        id: 'test-user',
        email: 'test@test.com',
        fullName: 'Test User',
        deletedAt: DateTime.now(),
      );

      final query = db.select(db.profiles)
        ..where((u) => u.id.equals('test-user') & u.deletedAt.isNull());
      final profile = await query.getSingleOrNull();

      expect(profile, isNull);
    });
  });
}

Future<void> _insertProfile(
  AppDatabase db, {
  required String id,
  required String email,
  String? fullName,
  String? bio,
  String? location,
  DateTime? deletedAt,
}) async {
  await db.into(db.profiles).insert(
        ProfilesCompanion.insert(
          id: id,
          email: email,
          fullName: Value(fullName),
          bio: Value(bio),
          location: Value(location),
          deletedAt: Value(deletedAt),
        ),
      );
}

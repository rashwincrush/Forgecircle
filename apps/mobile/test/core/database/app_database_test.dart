import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('schema is created and sync metadata is seeded', () async {
    final rows = await db.select(db.syncMetadata).get();
    expect(rows.length, 11);
    expect(
      rows.map((r) => r.entity).toSet(),
      containsAll([
        'profiles',
        'tenants',
        'jobs',
        'job_applications',
        'events',
        'groups',
        'connections',
        'dm_messages',
        'mentors',
        'mentorship_relationships',
        'notifications',
      ]),
    );
  });

  test('a profile can be inserted and retrieved', () async {
    await db.into(db.profiles).insert(
          ProfilesCompanion.insert(
            id: 'user-1',
            email: 'test@example.com',
          ),
        );

    final profile = await (db.select(db.profiles)
          ..where((t) => t.id.equals('user-1')))
        .getSingle();

    expect(profile.email, 'test@example.com');
    expect(profile.isVerified, isFalse); // default
    expect(profile.mentorStatus, 'pending'); // default
  });

  test('a sync queue entry can be inserted and queried', () async {
    await db.into(db.syncQueue).insert(
          SyncQueueCompanion.insert(
            id: 'op-1',
            entity: 'jobs',
            operation: 'insert',
            payload: '{"title":"Engineer"}',
          ),
        );

    final queue = await db.select(db.syncQueue).get();
    expect(queue, hasLength(1));
    expect(queue.first.operation, 'insert');
    expect(queue.first.attempts, 0); // default
  });

  test('sync metadata lastSyncedAt can be updated', () async {
    final now = DateTime.utc(2026, 7, 25, 12);
    await (db.update(db.syncMetadata)..where((t) => t.entity.equals('jobs')))
        .write(SyncMetadataCompanion(lastSyncedAt: Value(now)));

    final row = await (db.select(db.syncMetadata)
          ..where((t) => t.entity.equals('jobs')))
        .getSingle();

    // drift stores/reads DateTimes in local time by default, so compare
    // the instant rather than the wall-clock representation.
    expect(row.lastSyncedAt!.toUtc(), now);
  });
}

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/core/database/syncable_table.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('SyncStatus enum maps to and from string values', () {
    expect(SyncStatus.synced.value, 'synced');
    expect(SyncStatus.pending.value, 'pending');
    expect(SyncStatus.conflict.value, 'conflict');

    expect(SyncStatus.fromString('synced'), SyncStatus.synced);
    expect(SyncStatus.fromString('pending'), SyncStatus.pending);
    expect(SyncStatus.fromString('conflict'), SyncStatus.conflict);
  });

  test('SyncStatus.fromString falls back to synced on unknown value', () {
    expect(SyncStatus.fromString('unknown'), SyncStatus.synced);
    expect(SyncStatus.fromString(null), SyncStatus.synced);
  });

  test('syncable tables have version, sync_status, and deleted_at columns',
      () async {
    // Insert a profile — the sync metadata columns should have defaults.
    await db.into(db.profiles).insert(
          ProfilesCompanion.insert(
            id: 'p1',
            email: 'test@example.com',
          ),
        );

    final row = await (db.select(db.profiles)..where((t) => t.id.equals('p1')))
        .getSingle();

    // version defaults to 1
    expect(row.version, 1);
    // syncStatus defaults to 'synced'
    expect(row.syncStatus, SyncStatus.synced.value);
    // deletedAt is nullable, defaults to null
    expect(row.deletedAt, isNull);
  });

  test('sync metadata columns can be updated', () async {
    await db.into(db.profiles).insert(
          ProfilesCompanion.insert(
            id: 'p2',
            email: 'test2@example.com',
          ),
        );

    // Update to pending with version bump
    await (db.update(db.profiles)..where((t) => t.id.equals('p2'))).write(
      const ProfilesCompanion(
        version: Value(2),
        syncStatus: Value('pending'),
      ),
    );

    final row = await (db.select(db.profiles)..where((t) => t.id.equals('p2')))
        .getSingle();

    expect(row.version, 2);
    expect(row.syncStatus, SyncStatus.pending.value);
  });

  test('soft delete sets deleted_at without removing the row', () async {
    await db.into(db.jobs).insert(
          JobsCompanion.insert(
            id: 'j1',
            title: 'Software Engineer',
            location: 'Remote',
          ),
        );

    final deleteTime = DateTime.utc(2026, 7, 25, 10);
    await (db.update(db.jobs)..where((t) => t.id.equals('j1'))).write(
      JobsCompanion(deletedAt: Value(deleteTime)),
    );

    final row =
        await (db.select(db.jobs)..where((t) => t.id.equals('j1'))).getSingle();

    expect(row.deletedAt, isNotNull);
    // Row still exists (soft delete, not hard delete)
    expect(row.id, 'j1');
  });
}

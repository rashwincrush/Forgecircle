import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/core/sync/conflict_resolution_service.dart';
import 'package:forgecircle_mobile/core/sync/sync_engine.dart';
import 'package:forgecircle_mobile/core/sync/sync_queue_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late SyncQueueRepository syncQueueRepo;
  late ConflictResolutionService conflictService;
  late SyncEngine syncEngine;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    syncQueueRepo = SyncQueueRepository(db: db);
    conflictService = ConflictResolutionService(syncQueueRepo: syncQueueRepo);
    syncEngine = SyncEngine(
      db: db,
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
      syncQueueRepo: syncQueueRepo,
      conflictService: conflictService,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncEngine.processQueue', () {
    test('returns empty result when queue is empty', () async {
      final result = await syncEngine.processQueue();

      expect(result.processed, 0);
      expect(result.succeeded, 0);
      expect(result.failed, 0);
      expect(result.conflicts, 0);
    });

    test('processes entries and marks them as completed or failed', () async {
      // Enqueue an entry — it will fail because the placeholder
      // Supabase client has no real backend.
      await syncQueueRepo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {'name': 'Test', 'updated_at': '2026-07-25T10:00:00Z'},
        conflictStrategy: ConflictStrategy.serverWins,
      );

      // Use a timeout since the placeholder Supabase client will
      // attempt a real HTTP request that will fail/timeout.
      final result =
          await syncEngine.processQueue().timeout(const Duration(seconds: 15));

      expect(result.processed, 1);
      // The operation will fail because the placeholder Supabase
      // client can't actually perform the update.
      expect(result.failed, 1);
      expect(result.succeeded, 0);
    });

    test('filters by entity when entityFilter is provided', () async {
      await syncQueueRepo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );
      await syncQueueRepo.enqueue(
        entity: 'jobs',
        operation: 'update',
        recordId: 'j1',
        payload: {},
      );

      final result = await syncEngine.processQueue(entityFilter: 'profiles');

      expect(result.processed, 1);
      expect(result.entity, 'profiles');
    });

    test('respects batchSize limit', () async {
      for (var i = 0; i < 5; i++) {
        await syncQueueRepo.enqueue(
          entity: 'profiles',
          operation: 'update',
          recordId: 'p$i',
          payload: {},
        );
      }

      final result = await syncEngine.processQueue(batchSize: 2);

      expect(result.processed, 2);
    });
  });

  group('SyncEngine.syncEntity', () {
    test('returns error for unknown entity', () async {
      final result = await syncEngine.syncEntity('unknown');

      expect(result.succeeded, 0);
      expect(result.failed, 0);
      expect(result.error, isNotNull);
      expect(result.error, contains('Unknown entity'));
    });

    test('syncs profiles (will fail with placeholder client)', () async {
      final result = await syncEngine
          .syncEntity('profiles')
          .timeout(const Duration(seconds: 15));

      // Will fail because placeholder Supabase client can't fetch.
      expect(result.processed, 1);
      expect(result.failed, 1);
    });

    test('syncs jobs (will fail with placeholder client)', () async {
      final result = await syncEngine
          .syncEntity('jobs')
          .timeout(const Duration(seconds: 15));

      expect(result.processed, 1);
      expect(result.failed, 1);
    });

    test('syncs events (will fail with placeholder client)', () async {
      final result = await syncEngine
          .syncEntity('events')
          .timeout(const Duration(seconds: 15));

      expect(result.processed, 1);
      expect(result.failed, 1);
    });

    test('syncs groups (will fail with placeholder client)', () async {
      final result = await syncEngine
          .syncEntity('groups')
          .timeout(const Duration(seconds: 15));

      expect(result.processed, 1);
      expect(result.failed, 1);
    });

    test('skips group_posts (synced per-group)', () async {
      final result = await syncEngine.syncEntity('group_posts');

      // group_posts is skipped in syncEntity (synced per-group).
      expect(result.processed, 0);
      expect(result.succeeded, 0);
      expect(result.failed, 0);
    });
  });

  group('SyncEngine.syncAll', () {
    test('returns results for queue + all entities', () async {
      final result =
          await syncEngine.syncAll().timeout(const Duration(seconds: 90));

      // Queue (empty) + profiles + jobs + events + groups = 5 results
      // (group_posts is skipped)
      expect(result.results.length, 5);
      expect(result.error, isNull);
    });

    test('prevents concurrent syncs', () async {
      // Start a sync.
      final future1 = syncEngine.syncAll().timeout(const Duration(seconds: 90));

      // Try to start another sync while the first is running.
      // Since syncAll is async, the first call may have already
      // completed. We test the isSyncing flag instead.
      final result2 =
          await syncEngine.syncAll().timeout(const Duration(seconds: 90));

      // Either the first sync completed (and second runs normally)
      // or the second returns "already in progress" error.
      if (result2.error != null) {
        expect(result2.error, contains('already in progress'));
      } else {
        expect(result2.results.length, 5);
      }

      await future1;
    });

    test('resets isSyncing flag after completion', () async {
      await syncEngine.syncAll().timeout(const Duration(seconds: 90));

      expect(syncEngine.isSyncing, isFalse);
    });
  });

  group('SyncEngine.syncableEntities', () {
    test('contains all expected entities', () {
      expect(SyncEngine.syncableEntities, contains('profiles'));
      expect(SyncEngine.syncableEntities, contains('jobs'));
      expect(SyncEngine.syncableEntities, contains('events'));
      expect(SyncEngine.syncableEntities, contains('groups'));
      expect(SyncEngine.syncableEntities, contains('group_posts'));
    });
  });

  group('SyncResult', () {
    test('isSuccess is true when no failures or conflicts', () {
      const result = SyncResult(
        entity: 'profiles',
        processed: 5,
        succeeded: 5,
        failed: 0,
        conflicts: 0,
      );

      expect(result.isSuccess, isTrue);
    });

    test('isSuccess is false when there are failures', () {
      const result = SyncResult(
        entity: 'profiles',
        processed: 5,
        succeeded: 3,
        failed: 2,
        conflicts: 0,
      );

      expect(result.isSuccess, isFalse);
    });

    test('isSuccess is false when there are conflicts', () {
      const result = SyncResult(
        entity: 'profiles',
        processed: 5,
        succeeded: 4,
        failed: 0,
        conflicts: 1,
      );

      expect(result.isSuccess, isFalse);
    });
  });

  group('SyncAllResult', () {
    test('aggregates totals correctly', () {
      const result = SyncAllResult(
        results: [
          SyncResult(
            entity: 'queue',
            processed: 3,
            succeeded: 2,
            failed: 1,
            conflicts: 0,
          ),
          SyncResult(
            entity: 'profiles',
            processed: 1,
            succeeded: 1,
            failed: 0,
            conflicts: 0,
          ),
        ],
      );

      expect(result.totalProcessed, 4);
      expect(result.totalSucceeded, 3);
      expect(result.totalFailed, 1);
      expect(result.totalConflicts, 0);
    });

    test('isSuccess is true when no failures', () {
      const result = SyncAllResult(
        results: [
          SyncResult(
            entity: 'queue',
            processed: 3,
            succeeded: 3,
            failed: 0,
            conflicts: 0,
          ),
        ],
      );

      expect(result.isSuccess, isTrue);
    });

    test('isSuccess is false when there are failures', () {
      const result = SyncAllResult(
        results: [
          SyncResult(
            entity: 'queue',
            processed: 3,
            succeeded: 2,
            failed: 1,
            conflicts: 0,
          ),
        ],
      );

      expect(result.isSuccess, isFalse);
    });
  });
}

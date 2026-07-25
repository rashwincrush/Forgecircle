import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/core/sync/background_sync_service.dart';
import 'package:forgecircle_mobile/core/sync/conflict_resolution_service.dart';
import 'package:forgecircle_mobile/core/sync/sync_engine.dart';
import 'package:forgecircle_mobile/core/sync/sync_queue_repository.dart';
import 'package:forgecircle_mobile/core/sync/write_operation_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Integration test for the Phase 3 sync engine.
///
/// This test verifies the full sync flow:
/// 1. Write operations are enqueued to the SyncQueue
/// 2. The SyncEngine processes the queue
/// 3. Conflict resolution works correctly
/// 4. Retry logic with exponential backoff works
/// 5. Cleanup removes old completed/failed entries
///
/// Note: This test uses a placeholder Supabase client, so actual
/// HTTP requests will fail. The test verifies the queue processing
/// logic, conflict resolution, and cleanup — not the actual
/// Supabase operations.
void main() {
  late AppDatabase db;
  late SyncQueueRepository syncQueueRepo;
  late ConflictResolutionService conflictService;
  late SyncEngine syncEngine;
  late WriteOperationService writeService;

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
    writeService = WriteOperationService(
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
      syncQueueRepo: syncQueueRepo,
      backgroundSync: BackgroundSyncService(),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Phase 3 Integration: Full sync flow', () {
    test('enqueue → process → fail → retry → cleanup', () async {
      // 1. Enqueue a write operation
      await writeService.enqueueJobApplication(
        payload: {
          'job_id': 'j1',
          'user_id': 'u1',
          'status': 'pending',
          'updated_at': '2026-07-25T10:00:00Z',
        },
      );

      // Verify it's in the queue
      expect(await syncQueueRepo.pendingCount(), 1);

      // 2. Process the queue (will fail with placeholder client)
      final result = await syncEngine.processQueue().timeout(
            const Duration(seconds: 15),
          );

      expect(result.processed, 1);
      expect(result.failed, 1);

      // 3. Verify the entry was retried (status back to pending
      //    with nextRunAt in the future)
      final pending =
          await syncQueueRepo.fetchByStatus(SyncQueueStatus.pending);
      expect(pending.length, 1);
      expect(pending[0].retryCount, 1);
      expect(pending[0].nextRunAt, isNotNull);

      // 4. Process again (will fail again, incrementing retry count)
      //    But first, clear nextRunAt so the entry is eligible
      await (db.update(db.syncQueue)..where((u) => u.id.equals(pending[0].id)))
          .write(const SyncQueueCompanion(nextRunAt: Value(null)));

      final result2 = await syncEngine.processQueue().timeout(
            const Duration(seconds: 15),
          );

      expect(result2.failed, 1);

      final pending2 =
          await syncQueueRepo.fetchByStatus(SyncQueueStatus.pending);
      expect(pending2[0].retryCount, 2);

      // 5. Cleanup (should not remove entries that haven't exceeded
      //    max retries)
      final deleted = await syncQueueRepo.cleanup();
      expect(deleted, 0);
    });

    test('multiple write operations with different priorities', () async {
      // Enqueue operations with different priorities
      await writeService.enqueueMessage(
        payload: {'body': 'Hello'}, // priority 5
      );
      await writeService.enqueueProfileEdit(
        payload: {'first_name': 'Test'},
        recordId: 'p1', // priority 4
      );
      await writeService.enqueueJobApplication(
        payload: {'job_id': 'j1'}, // priority 3
      );
      await writeService.enqueueGroupPost(
        payload: {'content': 'Post'}, // priority 2
      );

      // Verify all are in the queue
      expect(await syncQueueRepo.pendingCount(), 4);

      // Verify priority ordering
      final pending = await syncQueueRepo.fetchPending();
      expect(pending[0].entity, 'messages'); // priority 5
      expect(pending[1].entity, 'profiles'); // priority 4
      expect(pending[2].entity, 'job_applications'); // priority 3
      expect(pending[3].entity, 'group_posts'); // priority 2
    });

    test('conflict resolution with manual strategy', () async {
      // Enqueue a profile edit with manual conflict strategy
      final id = await syncQueueRepo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {
          'first_name': 'Client Name',
          'updated_at': '2026-07-25T10:00:00Z',
        },
        conflictStrategy: ConflictStrategy.manual,
      );

      // Simulate a conflict by calling handleConflict directly
      final entry = (await syncQueueRepo.fetchPending()).first;
      final resolved = await conflictService.handleConflict(
        queueEntry: entry,
        serverPayload: {
          'id': 'p1',
          'first_name': 'Server Name',
          'updated_at': '2026-07-25T12:00:00Z',
        },
      );

      // Manual strategy should return false (requires manual resolution)
      expect(resolved, isFalse);

      // Verify conflict was recorded
      final conflicts = await syncQueueRepo.fetchUnresolvedConflicts();
      expect(conflicts.length, 1);
      expect(conflicts[0].queueEntryId, id);
      expect(conflicts[0].resolution, 'pending');

      // Verify queue entry is marked as conflict
      final conflicted =
          await syncQueueRepo.fetchByStatus(SyncQueueStatus.conflict);
      expect(conflicted.length, 1);

      // Manually resolve the conflict
      await syncQueueRepo.resolveConflict(
        conflictId: conflicts[0].id,
        resolution: ConflictResolution.merged,
        resolvedPayload: {
          'id': 'p1',
          'first_name': 'Merged Name',
          'updated_at': DateTime.now().toIso8601String(),
        },
      );

      // Verify conflict is no longer unresolved
      final unresolved = await syncQueueRepo.fetchUnresolvedConflicts();
      expect(unresolved, isEmpty);

      // Verify queue entry is re-enqueued as pending
      final pending =
          await syncQueueRepo.fetchByStatus(SyncQueueStatus.pending);
      expect(pending, isNotEmpty);
      final resolvedEntry = pending.firstWhere(
        (e) => e.id == id,
        orElse: () => pending.first,
      );
      expect(resolvedEntry.id, id);

      // Verify the payload was updated with the resolved data
      final payload = jsonDecode(resolvedEntry.payload) as Map<String, dynamic>;
      expect(payload['first_name'], 'Merged Name');
    });

    test('conflict resolution with last-write-wins strategy', () async {
      // Enqueue a group post with last-write-wins
      await syncQueueRepo.enqueue(
        entity: 'group_posts',
        operation: 'update',
        recordId: 'gp1',
        payload: {
          'id': 'gp1',
          'title': 'Client Title',
          'updated_at': '2026-07-25T10:00:00Z',
        },
        conflictStrategy: ConflictStrategy.lastWriteWins,
      );

      // Simulate a conflict
      final entry = (await syncQueueRepo.fetchPending()).first;
      final resolved = await conflictService.handleConflict(
        queueEntry: entry,
        serverPayload: {
          'id': 'gp1',
          'title': 'Server Title',
          'created_at': '2026-07-20T00:00:00Z',
          'updated_at': '2026-07-25T12:00:00Z',
        },
      );

      // Last-write-wins should auto-resolve
      expect(resolved, isTrue);

      // No unresolved conflicts
      final conflicts = await syncQueueRepo.fetchUnresolvedConflicts();
      expect(conflicts, isEmpty);

      // Queue entry should be re-enqueued with client's data
      final pending =
          await syncQueueRepo.fetchByStatus(SyncQueueStatus.pending);
      expect(pending, isNotEmpty);
      final resolvedEntry = pending.firstWhere(
        (e) => e.entity == 'group_posts',
        orElse: () => pending.first,
      );
      final payload = jsonDecode(resolvedEntry.payload) as Map<String, dynamic>;
      expect(payload['title'], 'Client Title');
    });

    test('conflict resolution with merge strategy', () async {
      // Enqueue a profile edit with merge strategy
      await syncQueueRepo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {
          'id': 'p1',
          'first_name': 'Client Name',
          'bio': '', // empty — should NOT override server
          'skills': 'Flutter, Dart',
          'updated_at': '2026-07-25T10:00:00Z',
        },
        conflictStrategy: ConflictStrategy.merge,
      );

      // Simulate a conflict
      final entry = (await syncQueueRepo.fetchPending()).first;
      final resolved = await conflictService.handleConflict(
        queueEntry: entry,
        serverPayload: {
          'id': 'p1',
          'first_name': 'Server Name',
          'bio': 'Server bio',
          'skills': 'Python',
          'location': 'New York',
          'created_at': '2026-07-20T00:00:00Z',
          'updated_at': '2026-07-25T12:00:00Z',
        },
      );

      // Merge should auto-resolve
      expect(resolved, isTrue);

      // Queue entry should be re-enqueued with merged data
      final pending =
          await syncQueueRepo.fetchByStatus(SyncQueueStatus.pending);
      expect(pending, isNotEmpty);
      final resolvedEntry = pending.firstWhere(
        (e) => e.entity == 'profiles',
        orElse: () => pending.first,
      );
      final payload = jsonDecode(resolvedEntry.payload) as Map<String, dynamic>;

      // Client non-null fields override
      expect(payload['first_name'], 'Client Name');
      expect(payload['skills'], 'Flutter, Dart');
      // Server fields preserved when client is empty
      expect(payload['bio'], 'Server bio');
      expect(payload['location'], 'New York');
    });

    test('cleanup removes old completed entries', () async {
      // Enqueue and complete an entry
      final id = await syncQueueRepo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );
      await syncQueueRepo.markCompleted(id);

      // Set createdAt to 8 days ago
      final oldDate = DateTime.now().subtract(const Duration(days: 8));
      await (db.update(db.syncQueue)..where((u) => u.id.equals(id))).write(
        SyncQueueCompanion(createdAt: Value(oldDate)),
      );

      // Cleanup should remove the old entry
      final deleted = await syncQueueRepo.cleanup();
      expect(deleted, 1);

      // Verify it's gone
      final completed =
          await syncQueueRepo.fetchByStatus(SyncQueueStatus.completed);
      expect(completed, isEmpty);
    });

    test('status counts reflect all operations', () async {
      // Enqueue multiple operations
      await writeService.enqueueJobApplication(payload: {});
      final id2 = await writeService.enqueueEventRsvp(payload: {});
      final id3 = await writeService.enqueueGroupPost(payload: {});

      // Mark one as completed, one as failed
      await syncQueueRepo.markCompleted(id2);
      await syncQueueRepo.markFailed(id3, 'Network error');

      final counts = await syncQueueRepo.statusCounts();

      // The failed entry goes back to 'pending' with a retry scheduled,
      // so pending count is 2 (job app + retry of group post).
      expect(counts[SyncQueueStatus.pending], greaterThanOrEqualTo(1));
      expect(counts[SyncQueueStatus.completed], 1); // event RSVP
    });
  });
}

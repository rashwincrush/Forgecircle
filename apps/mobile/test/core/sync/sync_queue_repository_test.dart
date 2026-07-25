import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/core/sync/sync_queue_repository.dart';

void main() {
  late AppDatabase db;
  late SyncQueueRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SyncQueueRepository(db: db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncQueueRepository.enqueue', () {
    test('enqueues an entry with default values', () async {
      final id = await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {'first_name': 'Test', 'bio': 'Hello'},
      );

      expect(id, isNotEmpty);

      final pending = await repo.fetchPending();
      expect(pending.length, 1);
      expect(pending[0].id, id);
      expect(pending[0].entity, 'profiles');
      expect(pending[0].operation, 'update');
      expect(pending[0].recordId, 'p1');
      expect(pending[0].status, 'pending');
      expect(pending[0].retryCount, 0);
      expect(pending[0].priority, 0);
    });

    test('enqueues with conflict strategy and priority', () async {
      final id = await repo.enqueue(
        entity: 'group_posts',
        operation: 'insert',
        payload: {'title': 'New Post'},
        conflictStrategy: ConflictStrategy.lastWriteWins,
        priority: 5,
      );

      final pending = await repo.fetchPending();
      expect(pending[0].id, id);
      expect(pending[0].conflictStrategy, 'last_write_wins');
      expect(pending[0].priority, 5);
    });
  });

  group('SyncQueueRepository.fetchPending', () {
    test('returns empty list when no pending entries', () async {
      final pending = await repo.fetchPending();
      expect(pending, isEmpty);
    });

    test('orders by priority desc then createdAt asc', () async {
      await repo.enqueue(
        entity: 'jobs',
        operation: 'update',
        recordId: 'j1',
        payload: {},
        priority: 1,
      );
      await repo.enqueue(
        entity: 'events',
        operation: 'update',
        recordId: 'e1',
        payload: {},
        priority: 5,
      );
      await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
        priority: 3,
      );

      final pending = await repo.fetchPending();

      expect(pending.length, 3);
      expect(pending[0].entity, 'events'); // priority 5
      expect(pending[1].entity, 'profiles'); // priority 3
      expect(pending[2].entity, 'jobs'); // priority 1
    });

    test('respects nextRunAt (does not return future-scheduled entries)',
        () async {
      final id = await repo.enqueue(
        entity: 'jobs',
        operation: 'update',
        recordId: 'j1',
        payload: {},
      );

      // Mark as failed to schedule a retry in the future.
      await repo.markFailed(id, 'Network error');

      final pending = await repo.fetchPending();
      // The entry should have nextRunAt in the future, so it should
      // not be returned.
      expect(pending, isEmpty);
    });

    test('limits results to specified limit', () async {
      for (var i = 0; i < 5; i++) {
        await repo.enqueue(
          entity: 'jobs',
          operation: 'update',
          recordId: 'j$i',
          payload: {},
        );
      }

      final pending = await repo.fetchPending(limit: 2);
      expect(pending.length, 2);
    });
  });

  group('SyncQueueRepository.markProcessing', () {
    test('updates status to processing', () async {
      final id = await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );

      await repo.markProcessing(id);

      final processing = await repo.fetchByStatus(SyncQueueStatus.processing);
      expect(processing.length, 1);
      expect(processing[0].id, id);
    });
  });

  group('SyncQueueRepository.markCompleted', () {
    test('updates status to completed', () async {
      final id = await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );

      await repo.markCompleted(id);

      final completed = await repo.fetchByStatus(SyncQueueStatus.completed);
      expect(completed.length, 1);
      expect(completed[0].id, id);
    });
  });

  group('SyncQueueRepository.markFailed', () {
    test('schedules retry with backoff when under max retries', () async {
      final id = await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );

      await repo.markFailed(id, 'Network error');

      final pending = await repo.fetchByStatus(SyncQueueStatus.pending);
      expect(pending.length, 1);
      expect(pending[0].retryCount, 1);
      expect(pending[0].attempts, 1);
      expect(pending[0].lastError, 'Network error');
      expect(pending[0].nextRunAt, isNotNull);
    });

    test('permanently fails after max retries', () async {
      final id = await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );

      // Mark failed maxRetries times.
      for (var i = 0; i < SyncQueueRepository.maxRetries; i++) {
        await repo.markFailed(id, 'Persistent error');
      }

      final failed = await repo.fetchByStatus(SyncQueueStatus.failed);
      expect(failed.length, 1);
      expect(failed[0].id, id);
      expect(failed[0].retryCount, SyncQueueRepository.maxRetries);
    });
  });

  group('SyncQueueRepository.markConflict', () {
    test('creates a conflict record and marks entry as conflict', () async {
      final id = await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {'first_name': 'Client'},
        conflictStrategy: ConflictStrategy.manual,
      );

      await repo.markConflict(
        queueEntryId: id,
        serverPayload: {'first_name': 'Server'},
      );

      final conflicts = await repo.fetchUnresolvedConflicts();
      expect(conflicts.length, 1);
      expect(conflicts[0].queueEntryId, id);
      expect(conflicts[0].entity, 'profiles');
      expect(conflicts[0].resolution, 'pending');

      final conflicted = await repo.fetchByStatus(SyncQueueStatus.conflict);
      expect(conflicted.length, 1);
    });
  });

  group('SyncQueueRepository.resolveConflict', () {
    test('resolves conflict with client payload', () async {
      final id = await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {'first_name': 'Client'},
        conflictStrategy: ConflictStrategy.manual,
      );

      await repo.markConflict(
        queueEntryId: id,
        serverPayload: {'first_name': 'Server'},
      );

      final conflicts = await repo.fetchUnresolvedConflicts();
      final conflictId = conflicts[0].id;

      await repo.resolveConflict(
        conflictId: conflictId,
        resolution: ConflictResolution.client,
        resolvedPayload: {'first_name': 'Client'},
      );

      // Conflict should no longer be unresolved.
      final unresolved = await repo.fetchUnresolvedConflicts();
      expect(unresolved, isEmpty);

      // Queue entry should be re-enqueued as pending.
      final pending = await repo.fetchByStatus(SyncQueueStatus.pending);
      expect(pending.length, 1);
      expect(pending[0].id, id);
    });
  });

  group('SyncQueueRepository.cleanup', () {
    test('removes completed entries older than cutoff', () async {
      final id = await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );
      await repo.markCompleted(id);

      // Manually set createdAt to 8 days ago.
      final oldDate = DateTime.now().subtract(const Duration(days: 8));
      await (db.update(db.syncQueue)..where((u) => u.id.equals(id))).write(
        SyncQueueCompanion(createdAt: Value(oldDate)),
      );

      final deleted = await repo.cleanup();
      expect(deleted, 1);

      final completed = await repo.fetchByStatus(SyncQueueStatus.completed);
      expect(completed, isEmpty);
    });

    test('does not remove recent completed entries', () async {
      final id = await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );
      await repo.markCompleted(id);

      final deleted = await repo.cleanup();
      expect(deleted, 0);
    });
  });

  group('SyncQueueRepository.statusCounts', () {
    test('returns counts for each status', () async {
      await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );
      final id2 = await repo.enqueue(
        entity: 'jobs',
        operation: 'update',
        recordId: 'j1',
        payload: {},
      );
      await repo.markCompleted(id2);

      final counts = await repo.statusCounts();

      expect(counts[SyncQueueStatus.pending], 1);
      expect(counts[SyncQueueStatus.completed], 1);
      expect(counts[SyncQueueStatus.processing], 0);
    });
  });

  group('SyncQueueRepository.pendingCount', () {
    test('returns count of pending entries ready to run', () async {
      await repo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {},
      );
      await repo.enqueue(
        entity: 'jobs',
        operation: 'update',
        recordId: 'j1',
        payload: {},
      );

      final count = await repo.pendingCount();
      expect(count, 2);
    });
  });

  group('ConflictStrategy', () {
    test('fromLabel returns correct strategy', () {
      expect(
        ConflictStrategy.fromLabel('last_write_wins'),
        ConflictStrategy.lastWriteWins,
      );
      expect(
        ConflictStrategy.fromLabel('server_wins'),
        ConflictStrategy.serverWins,
      );
      expect(
        ConflictStrategy.fromLabel('merge'),
        ConflictStrategy.merge,
      );
      expect(
        ConflictStrategy.fromLabel('manual'),
        ConflictStrategy.manual,
      );
    });

    test('fromLabel defaults to serverWins for unknown', () {
      expect(
        ConflictStrategy.fromLabel('unknown'),
        ConflictStrategy.serverWins,
      );
      expect(
        ConflictStrategy.fromLabel(null),
        ConflictStrategy.serverWins,
      );
    });

    test('label round-trips', () {
      for (final strategy in ConflictStrategy.values) {
        expect(ConflictStrategy.fromLabel(strategy.label), strategy);
      }
    });
  });
}

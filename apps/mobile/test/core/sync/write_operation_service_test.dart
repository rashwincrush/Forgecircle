import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/core/sync/background_sync_service.dart';
import 'package:forgecircle_mobile/core/sync/sync_queue_repository.dart';
import 'package:forgecircle_mobile/core/sync/write_operation_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late SyncQueueRepository syncQueueRepo;
  late BackgroundSyncService backgroundSync;
  late WriteOperationService writeService;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    syncQueueRepo = SyncQueueRepository(db: db);
    backgroundSync = BackgroundSyncService();
    writeService = WriteOperationService(
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
      syncQueueRepo: syncQueueRepo,
      backgroundSync: backgroundSync,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('WriteOperationService.enqueueJobApplication', () {
    test('enqueues with server-wins conflict strategy', () async {
      await writeService.enqueueJobApplication(
        payload: {
          'job_id': 'j1',
          'user_id': 'u1',
          'status': 'pending',
        },
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending.length, 1);
      expect(pending[0].entity, 'job_applications');
      expect(pending[0].operation, 'insert');
      expect(pending[0].conflictStrategy, 'server_wins');
      expect(pending[0].priority, 3);
    });

    test('enqueues update when recordId is provided', () async {
      await writeService.enqueueJobApplication(
        payload: {'status': 'accepted'},
        recordId: 'app1',
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending[0].operation, 'update');
      expect(pending[0].recordId, 'app1');
    });
  });

  group('WriteOperationService.enqueueEventRsvp', () {
    test('enqueues with server-wins conflict strategy', () async {
      await writeService.enqueueEventRsvp(
        payload: {
          'event_id': 'e1',
          'user_id': 'u1',
          'status': 'attending',
        },
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending.length, 1);
      expect(pending[0].entity, 'event_rsvps');
      expect(pending[0].operation, 'insert');
      expect(pending[0].conflictStrategy, 'server_wins');
      expect(pending[0].priority, 3);
    });

    test('enqueues update when recordId is provided', () async {
      await writeService.enqueueEventRsvp(
        payload: {'status': 'not_attending'},
        recordId: 'rsvp1',
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending[0].operation, 'update');
      expect(pending[0].recordId, 'rsvp1');
    });
  });

  group('WriteOperationService.enqueueGroupPost', () {
    test('enqueues insert with last-write-wins', () async {
      await writeService.enqueueGroupPost(
        payload: {
          'group_id': 'g1',
          'author_id': 'u1',
          'content': 'Hello world',
        },
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending.length, 1);
      expect(pending[0].entity, 'group_posts');
      expect(pending[0].operation, 'insert');
      expect(pending[0].conflictStrategy, 'last_write_wins');
      expect(pending[0].priority, 2);
    });

    test('enqueues update when recordId is provided', () async {
      await writeService.enqueueGroupPost(
        payload: {'content': 'Updated content'},
        recordId: 'post1',
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending[0].operation, 'update');
      expect(pending[0].recordId, 'post1');
    });

    test('enqueues delete when isDelete is true', () async {
      await writeService.enqueueGroupPost(
        payload: {},
        recordId: 'post1',
        isDelete: true,
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending[0].operation, 'delete');
      expect(pending[0].recordId, 'post1');
    });
  });

  group('WriteOperationService.enqueueProfileEdit', () {
    test('enqueues with merge conflict strategy', () async {
      await writeService.enqueueProfileEdit(
        payload: {
          'first_name': 'Updated',
          'bio': 'New bio',
        },
        recordId: 'p1',
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending.length, 1);
      expect(pending[0].entity, 'profiles');
      expect(pending[0].operation, 'update');
      expect(pending[0].recordId, 'p1');
      expect(pending[0].conflictStrategy, 'merge');
      expect(pending[0].priority, 4);
    });
  });

  group('WriteOperationService.enqueueMessage', () {
    test('enqueues insert with last-write-wins', () async {
      await writeService.enqueueMessage(
        payload: {
          'conversation_id': 'c1',
          'sender_id': 'u1',
          'body': 'Hello',
        },
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending.length, 1);
      expect(pending[0].entity, 'messages');
      expect(pending[0].operation, 'insert');
      expect(pending[0].conflictStrategy, 'last_write_wins');
      expect(pending[0].priority, 5);
    });

    test('enqueues delete when isDelete is true', () async {
      await writeService.enqueueMessage(
        payload: {},
        recordId: 'msg1',
        isDelete: true,
      );

      final pending = await syncQueueRepo.fetchPending();
      expect(pending[0].operation, 'delete');
      expect(pending[0].recordId, 'msg1');
    });
  });

  group('WriteOperationService.pendingOperationsCount', () {
    test('returns count of pending operations', () async {
      await writeService.enqueueJobApplication(payload: {});
      await writeService.enqueueEventRsvp(payload: {});
      await writeService.enqueueGroupPost(payload: {});

      final count = await writeService.pendingOperationsCount();
      expect(count, 3);
    });

    test('returns 0 when no pending operations', () async {
      final count = await writeService.pendingOperationsCount();
      expect(count, 0);
    });
  });

  group('WriteOperationService.operationsStatusCounts', () {
    test('returns counts for each status', () async {
      await writeService.enqueueJobApplication(payload: {});
      final id2 = await writeService.enqueueEventRsvp(payload: {});
      await syncQueueRepo.markCompleted(id2);

      final counts = await writeService.operationsStatusCounts();

      expect(counts[SyncQueueStatus.pending], 1);
      expect(counts[SyncQueueStatus.completed], 1);
    });
  });
}

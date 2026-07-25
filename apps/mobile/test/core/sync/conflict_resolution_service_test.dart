import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/core/sync/conflict_resolution_service.dart';
import 'package:forgecircle_mobile/core/sync/sync_queue_repository.dart';

void main() {
  late AppDatabase db;
  late SyncQueueRepository syncQueueRepo;
  late ConflictResolutionService conflictService;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    syncQueueRepo = SyncQueueRepository(db: db);
    conflictService = ConflictResolutionService(syncQueueRepo: syncQueueRepo);
  });

  tearDown(() async {
    await db.close();
  });

  group('ConflictResolutionService.hasConflict', () {
    test('returns false when server updated_at is older', () {
      final clientPayload = {
        'id': 'p1',
        'name': 'Client',
        'updated_at': '2026-07-25T12:00:00Z',
      };
      final serverPayload = {
        'id': 'p1',
        'name': 'Server',
        'updated_at': '2026-07-25T10:00:00Z',
      };

      expect(
        conflictService.hasConflict(
          clientPayload: clientPayload,
          serverPayload: serverPayload,
        ),
        isFalse,
      );
    });

    test('returns true when server updated_at is newer', () {
      final clientPayload = {
        'id': 'p1',
        'name': 'Client',
        'updated_at': '2026-07-25T10:00:00Z',
      };
      final serverPayload = {
        'id': 'p1',
        'name': 'Server',
        'updated_at': '2026-07-25T12:00:00Z',
      };

      expect(
        conflictService.hasConflict(
          clientPayload: clientPayload,
          serverPayload: serverPayload,
        ),
        isTrue,
      );
    });

    test('returns false when updated_at is missing', () {
      final clientPayload = {'id': 'p1', 'name': 'Client'};
      final serverPayload = {
        'id': 'p1',
        'name': 'Server',
        'updated_at': '2026-07-25T12:00:00Z',
      };

      expect(
        conflictService.hasConflict(
          clientPayload: clientPayload,
          serverPayload: serverPayload,
        ),
        isFalse,
      );
    });

    test('returns false when both updated_at are equal', () {
      final clientPayload = {
        'id': 'p1',
        'name': 'Client',
        'updated_at': '2026-07-25T12:00:00Z',
      };
      final serverPayload = {
        'id': 'p1',
        'name': 'Server',
        'updated_at': '2026-07-25T12:00:00Z',
      };

      expect(
        conflictService.hasConflict(
          clientPayload: clientPayload,
          serverPayload: serverPayload,
        ),
        isFalse,
      );
    });
  });

  group('ConflictResolutionService.resolve', () {
    test('last_write_wins: client payload wins', () {
      final clientPayload = {
        'id': 'p1',
        'name': 'Client Name',
        'bio': 'Client bio',
        'updated_at': '2026-07-25T10:00:00Z',
      };
      final serverPayload = {
        'id': 'p1',
        'name': 'Server Name',
        'bio': 'Server bio',
        'created_at': '2026-07-20T00:00:00Z',
        'updated_at': '2026-07-25T12:00:00Z',
      };

      final resolved = conflictService.resolve(
        strategy: ConflictStrategy.lastWriteWins,
        clientPayload: clientPayload,
        serverPayload: serverPayload,
      )!;

      expect(resolved['name'], 'Client Name');
      expect(resolved['bio'], 'Client bio');
      expect(resolved['created_at'], '2026-07-20T00:00:00Z');
      expect(resolved['updated_at'], isNot('2026-07-25T10:00:00Z'));
    });

    test('server_wins: server payload wins', () {
      final clientPayload = {
        'id': 'p1',
        'name': 'Client Name',
        'updated_at': '2026-07-25T10:00:00Z',
      };
      final serverPayload = {
        'id': 'p1',
        'name': 'Server Name',
        'updated_at': '2026-07-25T12:00:00Z',
      };

      final resolved = conflictService.resolve(
        strategy: ConflictStrategy.serverWins,
        clientPayload: clientPayload,
        serverPayload: serverPayload,
      )!;

      expect(resolved['name'], 'Server Name');
      expect(resolved['updated_at'], '2026-07-25T12:00:00Z');
    });

    test('merge: non-null client fields override server fields', () {
      final clientPayload = {
        'id': 'p1',
        'name': 'Client Name',
        'bio': '', // empty — should NOT override
        'location': null, // null — should NOT override
        'skills': 'Flutter, Dart',
        'updated_at': '2026-07-25T10:00:00Z',
      };
      final serverPayload = {
        'id': 'p1',
        'name': 'Server Name',
        'bio': 'Server bio',
        'location': 'New York',
        'skills': 'Python',
        'created_at': '2026-07-20T00:00:00Z',
        'updated_at': '2026-07-25T12:00:00Z',
      };

      final resolved = conflictService.resolve(
        strategy: ConflictStrategy.merge,
        clientPayload: clientPayload,
        serverPayload: serverPayload,
      )!;

      // Client non-null, non-empty fields override.
      expect(resolved['name'], 'Client Name');
      expect(resolved['skills'], 'Flutter, Dart');
      // Server fields preserved when client is null/empty.
      expect(resolved['bio'], 'Server bio');
      expect(resolved['location'], 'New York');
      // System fields preserved from server.
      expect(resolved['created_at'], '2026-07-20T00:00:00Z');
      expect(resolved['id'], 'p1');
    });

    test('manual: returns null (requires manual resolution)', () {
      final clientPayload = {'id': 'p1', 'name': 'Client'};
      final serverPayload = {'id': 'p1', 'name': 'Server'};

      final resolved = conflictService.resolve(
        strategy: ConflictStrategy.manual,
        clientPayload: clientPayload,
        serverPayload: serverPayload,
      );

      expect(resolved, isNull);
    });
  });

  group('ConflictResolutionService.handleConflict', () {
    test('returns true when no conflict (client is newer)', () async {
      await syncQueueRepo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {
          'name': 'Client',
          'updated_at': '2026-07-25T12:00:00Z',
        },
        conflictStrategy: ConflictStrategy.serverWins,
      );

      final entry = (await syncQueueRepo.fetchPending()).first;
      final resolved = await conflictService.handleConflict(
        queueEntry: entry,
        serverPayload: {
          'name': 'Server',
          'updated_at': '2026-07-25T10:00:00Z',
        },
      );

      expect(resolved, isTrue);
      // No conflict should be recorded.
      final conflicts = await syncQueueRepo.fetchUnresolvedConflicts();
      expect(conflicts, isEmpty);
    });

    test('auto-resolves with last_write_wins strategy', () async {
      await syncQueueRepo.enqueue(
        entity: 'group_posts',
        operation: 'update',
        recordId: 'gp1',
        payload: {
          'title': 'Client Title',
          'updated_at': '2026-07-25T10:00:00Z',
        },
        conflictStrategy: ConflictStrategy.lastWriteWins,
      );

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

      expect(resolved, isTrue);
      // The conflict should be auto-resolved (not pending).
      final conflicts = await syncQueueRepo.fetchUnresolvedConflicts();
      expect(conflicts, isEmpty);
      // Queue entry should be re-enqueued as pending.
      final pending =
          await syncQueueRepo.fetchByStatus(SyncQueueStatus.pending);
      expect(pending.length, 1);
    });

    test('records conflict for manual strategy', () async {
      final id = await syncQueueRepo.enqueue(
        entity: 'profiles',
        operation: 'update',
        recordId: 'p1',
        payload: {
          'name': 'Client',
          'updated_at': '2026-07-25T10:00:00Z',
        },
        conflictStrategy: ConflictStrategy.manual,
      );

      final entry = (await syncQueueRepo.fetchPending()).first;
      final resolved = await conflictService.handleConflict(
        queueEntry: entry,
        serverPayload: {
          'name': 'Server',
          'updated_at': '2026-07-25T12:00:00Z',
        },
      );

      expect(resolved, isFalse);
      // Conflict should be recorded as unresolved.
      final conflicts = await syncQueueRepo.fetchUnresolvedConflicts();
      expect(conflicts.length, 1);
      expect(conflicts[0].queueEntryId, id);
    });
  });
}

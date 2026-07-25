import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/core/sync/conflict_resolution_service.dart';
import 'package:forgecircle_mobile/core/sync/realtime_subscriber.dart';
import 'package:forgecircle_mobile/core/sync/sync_engine.dart';
import 'package:forgecircle_mobile/core/sync/sync_queue_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late SyncQueueRepository syncQueueRepo;
  late ConflictResolutionService conflictService;
  late SyncEngine syncEngine;
  late RealtimeSubscriber subscriber;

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
    subscriber = RealtimeSubscriber(
      db: db,
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
      syncEngine: syncEngine,
    );
  });

  tearDown(() async {
    await subscriber.dispose();
    await db.close();
  });

  group('RealtimeEventType', () {
    test('fromPostgresChangeEvent maps insert', () {
      expect(
        RealtimeEventType.fromPostgresChangeEvent(PostgresChangeEvent.insert),
        RealtimeEventType.insert,
      );
    });

    test('fromPostgresChangeEvent maps update', () {
      expect(
        RealtimeEventType.fromPostgresChangeEvent(PostgresChangeEvent.update),
        RealtimeEventType.update,
      );
    });

    test('fromPostgresChangeEvent maps delete', () {
      expect(
        RealtimeEventType.fromPostgresChangeEvent(PostgresChangeEvent.delete),
        RealtimeEventType.delete,
      );
    });

    test('fromPostgresChangeEvent maps null to unknown', () {
      expect(
        RealtimeEventType.fromPostgresChangeEvent(null),
        RealtimeEventType.unknown,
      );
    });
  });

  group('RealtimeEvent', () {
    test('toString contains entity and type', () {
      const event = RealtimeEvent(
        entity: 'profiles',
        type: RealtimeEventType.insert,
        recordId: 'p1',
      );

      final str = event.toString();
      expect(str, contains('profiles'));
      expect(str, contains('insert'));
      expect(str, contains('p1'));
    });
  });

  group('RealtimeSubscriber', () {
    test('isSubscribed is false before subscribe()', () {
      expect(subscriber.isSubscribed, isFalse);
    });

    test('events stream is broadcast', () {
      // A broadcast stream allows multiple listeners.
      expect(subscriber.events.isBroadcast, isTrue);
    });

    test('subscribedEntities contains all expected entities', () {
      expect(RealtimeSubscriber.subscribedEntities, contains('profiles'));
      expect(RealtimeSubscriber.subscribedEntities, contains('jobs'));
      expect(RealtimeSubscriber.subscribedEntities, contains('events'));
      expect(RealtimeSubscriber.subscribedEntities, contains('groups'));
      expect(RealtimeSubscriber.subscribedEntities, contains('group_posts'));
    });

    test('dispose closes the event stream', () async {
      // Create a separate subscriber for disposal test.
      final sub = RealtimeSubscriber(
        db: db,
        supabase:
            SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
        syncEngine: syncEngine,
      );

      await sub.dispose();

      // The stream should be closed.
      expect(sub.events, emitsDone);
    });
  });
}

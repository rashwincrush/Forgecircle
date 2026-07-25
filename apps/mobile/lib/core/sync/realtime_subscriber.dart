import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../network/supabase_provider.dart';
import 'sync_engine.dart';

/// The type of realtime change event.
enum RealtimeEventType {
  insert,
  update,
  delete,
  unknown;

  static RealtimeEventType fromPostgresChangeEvent(PostgresChangeEvent? event) {
    switch (event) {
      case PostgresChangeEvent.insert:
        return RealtimeEventType.insert;
      case PostgresChangeEvent.update:
        return RealtimeEventType.update;
      case PostgresChangeEvent.delete:
        return RealtimeEventType.delete;
      default:
        return RealtimeEventType.unknown;
    }
  }
}

/// A realtime change event for a specific entity.
class RealtimeEvent {
  const RealtimeEvent({
    required this.entity,
    required this.type,
    this.recordId,
    this.newRecord,
    this.oldRecord,
  });

  final String entity;
  final RealtimeEventType type;
  final String? recordId;
  final Map<String, dynamic>? newRecord;
  final Map<String, dynamic>? oldRecord;

  @override
  String toString() => 'RealtimeEvent($entity, $type, recordId=$recordId)';
}

/// Subscriber for Supabase Realtime changes.
///
/// Subscribes to Postgres Changes for the specified entities and
/// invalidates the local Drift cache when changes are received.
/// On reconnection, triggers a full sync to catch up on any missed
/// changes.
class RealtimeSubscriber {
  RealtimeSubscriber({
    required this.db,
    required this.supabase,
    required this.syncEngine,
  });

  final AppDatabase db;
  final SupabaseClient supabase;
  final SyncEngine syncEngine;

  final Map<String, RealtimeChannel> _channels = {};
  final StreamController<RealtimeEvent> _eventController =
      StreamController<RealtimeEvent>.broadcast();

  bool _isSubscribed = false;
  bool _isReconnecting = false;

  /// Returns true if the subscriber is currently subscribed to
  /// realtime changes.
  bool get isSubscribed => _isSubscribed;

  /// Stream of realtime events for all subscribed entities.
  Stream<RealtimeEvent> get events => _eventController.stream;

  /// The entities to subscribe to.
  static const List<String> subscribedEntities = [
    'profiles',
    'jobs',
    'events',
    'groups',
    'group_posts',
  ];

  /// Subscribes to realtime changes for all subscribed entities.
  ///
  /// Each entity gets its own RealtimeChannel with a postgres_changes
  /// filter. When a change is received, the Drift cache is invalidated
  /// and a [RealtimeEvent] is emitted on the [events] stream.
  Future<void> subscribe() async {
    if (_isSubscribed) return;

    for (final entity in subscribedEntities) {
      final channel = supabase
          .channel('realtime:$entity')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: entity,
            callback: (payload) {
              _handleRealtimeEvent(entity, payload);
            },
          )
          .subscribe((status, error) {
        if (status == RealtimeSubscribeStatus.subscribed && _isReconnecting) {
          _isReconnecting = false;
          // Trigger a full sync on reconnection.
          _onReconnect();
        } else if (status == RealtimeSubscribeStatus.channelError ||
            status == RealtimeSubscribeStatus.timedOut) {
          _isReconnecting = true;
        }
      });

      _channels[entity] = channel;
    }

    _isSubscribed = true;
  }

  /// Unsubscribes from all realtime channels.
  Future<void> unsubscribe() async {
    if (!_isSubscribed) return;

    for (final channel in _channels.values) {
      await supabase.removeChannel(channel);
    }
    _channels.clear();
    _isSubscribed = false;
  }

  /// Handles a realtime change event for a specific entity.
  ///
  /// Invalidates the Drift cache for the affected record and emits
  /// a [RealtimeEvent] on the [events] stream.
  void _handleRealtimeEvent(String entity, PostgresChangePayload payload) {
    final eventType = RealtimeEventType.fromPostgresChangeEvent(
      payload.eventType,
    );

    final newRecord = payload.newRecord;
    final oldRecord = payload.oldRecord;
    final recordId = (newRecord['id'] ?? oldRecord['id']) as String?;

    final event = RealtimeEvent(
      entity: entity,
      type: eventType,
      recordId: recordId,
      newRecord: newRecord,
      oldRecord: oldRecord,
    );

    _eventController.add(event);

    // Invalidate the Drift cache for the affected record.
    _invalidateCache(event);
  }

  /// Invalidates the Drift cache for a realtime event.
  ///
  /// For inserts and updates: upserts the new record into the cache.
  /// For deletes: removes the record from the cache.
  void _invalidateCache(RealtimeEvent event) {
    switch (event.type) {
      case RealtimeEventType.insert:
      case RealtimeEventType.update:
        if (event.newRecord != null) {
          _upsertCache(event.entity, event.newRecord!);
        }
      case RealtimeEventType.delete:
        if (event.recordId != null) {
          _deleteCache(event.entity, event.recordId!);
        }
      case RealtimeEventType.unknown:
        // Unknown event type — trigger a full sync to be safe.
        _onReconnect();
    }
  }

  /// Upserts a record into the Drift cache.
  ///
  /// This is a lightweight cache update — it only updates the
  /// essential fields. A full sync will bring in the complete data.
  void _upsertCache(String entity, Map<String, dynamic> record) {
    // The actual upsert logic is handled by the entity-specific
    // repositories. Here we just trigger a sync for the entity
    // to refresh the cache with the latest data.
    // This is a fire-and-forget operation.
    syncEngine.syncEntity(entity);
  }

  /// Deletes a record from the Drift cache.
  void _deleteCache(String entity, String recordId) {
    // Fire-and-forget cache deletion.
    _deleteFromCache(entity, recordId);
  }

  /// Performs the actual cache deletion for a given entity and
  /// record ID.
  Future<void> _deleteFromCache(String entity, String recordId) async {
    try {
      switch (entity) {
        case 'profiles':
          await (db.delete(db.profiles)..where((u) => u.id.equals(recordId)))
              .go();
        case 'jobs':
          await (db.delete(db.jobs)..where((u) => u.id.equals(recordId))).go();
        case 'events':
          await (db.delete(db.events)..where((u) => u.id.equals(recordId)))
              .go();
        case 'groups':
          await (db.delete(db.groups)..where((u) => u.id.equals(recordId)))
              .go();
        case 'group_posts':
          await (db.delete(db.groupPosts)..where((u) => u.id.equals(recordId)))
              .go();
      }
    } on Exception {
      // Ignore cache deletion errors — the next full sync will
      // reconcile the cache.
    }
  }

  /// Called when the realtime connection is reconnected.
  ///
  /// Triggers a full sync to catch up on any changes that were
  /// missed while the connection was down.
  void _onReconnect() {
    // Fire-and-forget full sync.
    syncEngine.syncAll();
  }

  /// Disposes the subscriber and closes the event stream.
  Future<void> dispose() async {
    await unsubscribe();
    await _eventController.close();
  }
}

/// Provides a singleton [RealtimeSubscriber].
final realtimeSubscriberProvider = Provider<RealtimeSubscriber>((ref) {
  return RealtimeSubscriber(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
    syncEngine: ref.read(syncEngineProvider),
  );
});

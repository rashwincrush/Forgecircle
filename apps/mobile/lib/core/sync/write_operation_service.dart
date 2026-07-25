import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'background_sync_service.dart';
import 'sync_queue_repository.dart';

/// Service for enqueuing write operations to the sync queue and
/// triggering background sync.
///
/// Each write operation is:
/// 1. Enqueued to the SyncQueue with the appropriate conflict strategy
/// 2. Applied optimistically to the local Drift cache (by the caller)
/// 3. A background queue processing task is registered to replay the
///    operation to Supabase when network is available
class WriteOperationService {
  WriteOperationService({
    required this.supabase,
    required this.syncQueueRepo,
    required this.backgroundSync,
  });

  final SupabaseClient supabase;
  final SyncQueueRepository syncQueueRepo;
  final BackgroundSyncService backgroundSync;

  /// Enqueues a job application write operation.
  ///
  /// Uses server-wins conflict strategy because job applications
  /// are authoritative data — the server's status (pending,
  /// accepted, rejected) should always win over the client.
  Future<String> enqueueJobApplication({
    required Map<String, dynamic> payload,
    String? recordId,
  }) async {
    final id = await syncQueueRepo.enqueue(
      entity: 'job_applications',
      operation: recordId == null ? 'insert' : 'update',
      recordId: recordId,
      payload: payload,
      conflictStrategy: ConflictStrategy.serverWins,
      priority: 3,
    );

    await _triggerQueueProcessing();
    return id;
  }

  /// Enqueues an event RSVP write operation.
  ///
  /// Uses server-wins conflict strategy because RSVPs are
  /// authoritative data — the server's attendance count must be
  /// accurate.
  Future<String> enqueueEventRsvp({
    required Map<String, dynamic> payload,
    String? recordId,
  }) async {
    final id = await syncQueueRepo.enqueue(
      entity: 'event_rsvps',
      operation: recordId == null ? 'insert' : 'update',
      recordId: recordId,
      payload: payload,
      conflictStrategy: ConflictStrategy.serverWins,
      priority: 3,
    );

    await _triggerQueueProcessing();
    return id;
  }

  /// Enqueues a group post write operation.
  ///
  /// Uses last-write-wins conflict strategy because group posts
  /// are user-generated content — the user's latest edit should
  /// win.
  Future<String> enqueueGroupPost({
    required Map<String, dynamic> payload,
    String? recordId,
    bool isDelete = false,
  }) async {
    final id = await syncQueueRepo.enqueue(
      entity: 'group_posts',
      operation: isDelete ? 'delete' : (recordId == null ? 'insert' : 'update'),
      recordId: recordId,
      payload: payload,
      conflictStrategy: ConflictStrategy.lastWriteWins,
      priority: 2,
    );

    await _triggerQueueProcessing();
    return id;
  }

  /// Enqueues a profile edit write operation.
  ///
  /// Uses merge conflict strategy because profile edits are
  /// field-level — the user's non-null fields should override the
  /// server, but server-only fields should be preserved.
  Future<String> enqueueProfileEdit({
    required Map<String, dynamic> payload,
    required String recordId,
  }) async {
    final id = await syncQueueRepo.enqueue(
      entity: 'profiles',
      operation: 'update',
      recordId: recordId,
      payload: payload,
      conflictStrategy: ConflictStrategy.merge,
      priority: 4,
    );

    await _triggerQueueProcessing();
    return id;
  }

  /// Enqueues a message write operation.
  ///
  /// Uses last-write-wins conflict strategy because messages are
  /// user-generated content — the user's latest edit should win.
  Future<String> enqueueMessage({
    required Map<String, dynamic> payload,
    String? recordId,
    bool isDelete = false,
  }) async {
    final id = await syncQueueRepo.enqueue(
      entity: 'messages',
      operation: isDelete ? 'delete' : (recordId == null ? 'insert' : 'update'),
      recordId: recordId,
      payload: payload,
      conflictStrategy: ConflictStrategy.lastWriteWins,
      priority: 5,
    );

    await _triggerQueueProcessing();
    return id;
  }

  /// Triggers a background queue processing task to replay the
  /// enqueued operation to Supabase.
  Future<void> _triggerQueueProcessing() async {
    try {
      await backgroundSync.registerQueueProcessing(
        initialDelay: const Duration(seconds: 5),
      );
    } on Object catch (_) {
      // If Workmanager is not available (e.g., in tests or when
      // the binding hasn't been initialized), the operation will
      // be processed by the next periodic sync.
    }
  }

  /// Returns the count of pending write operations.
  Future<int> pendingOperationsCount() async {
    return syncQueueRepo.pendingCount();
  }

  /// Returns status counts for all write operations.
  Future<Map<SyncQueueStatus, int>> operationsStatusCounts() async {
    return syncQueueRepo.statusCounts();
  }
}

/// Provides a singleton [WriteOperationService].
final writeOperationServiceProvider = Provider<WriteOperationService>(
  (ref) {
    return WriteOperationService(
      supabase: Supabase.instance.client,
      syncQueueRepo: ref.read(syncQueueRepositoryProvider),
      backgroundSync: ref.read(backgroundSyncServiceProvider),
    );
  },
);

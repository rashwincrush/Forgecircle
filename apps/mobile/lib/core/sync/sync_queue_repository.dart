import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Status of a sync queue entry.
enum SyncQueueStatus {
  pending,
  processing,
  completed,
  failed,
  conflict;

  String get label => name;
}

/// Conflict resolution strategy.
enum ConflictStrategy {
  lastWriteWins,
  serverWins,
  merge,
  manual;

  String get label {
    switch (this) {
      case ConflictStrategy.lastWriteWins:
        return 'last_write_wins';
      case ConflictStrategy.serverWins:
        return 'server_wins';
      case ConflictStrategy.merge:
        return 'merge';
      case ConflictStrategy.manual:
        return 'manual';
    }
  }

  static ConflictStrategy fromLabel(String? label) {
    switch (label) {
      case 'last_write_wins':
        return ConflictStrategy.lastWriteWins;
      case 'server_wins':
        return ConflictStrategy.serverWins;
      case 'merge':
        return ConflictStrategy.merge;
      case 'manual':
        return ConflictStrategy.manual;
      default:
        return ConflictStrategy.serverWins;
    }
  }
}

/// Resolution status for a sync conflict.
enum ConflictResolution {
  pending,
  client,
  server,
  merged,
  manual;

  String get label => name;
}

/// Repository for managing the sync queue and conflict resolution.
///
/// Provides methods for enqueuing write operations, fetching pending
/// entries, marking entries as processed/failed/conflict, and managing
/// the exponential backoff schedule. Also handles conflict detection
/// and resolution.
class SyncQueueRepository {
  SyncQueueRepository({required this.db});

  final AppDatabase db;

  /// Maximum retry attempts before an entry is permanently failed.
  static const int maxRetries = 5;

  /// Minimum backoff delay (30 seconds).
  static const Duration minBackoff = Duration(seconds: 30);

  /// Maximum backoff delay (5 minutes).
  static const Duration maxBackoff = Duration(minutes: 5);

  /// Enqueues a write operation into the sync queue.
  ///
  /// [entity] is the target table name, [operation] is 'insert',
  /// 'update', or 'delete', [recordId] is the PK of the affected row
  /// (null for inserts), [payload] is the JSON-encodable row data,
  /// [conflictStrategy] specifies how to handle conflicts, and
  /// [priority] higher = more urgent (0 = default).
  Future<String> enqueue({
    required String entity,
    required String operation,
    String? recordId,
    required Map<String, dynamic> payload,
    ConflictStrategy? conflictStrategy,
    int priority = 0,
  }) async {
    final id = _generateUuid();
    final now = DateTime.now();

    await db.into(db.syncQueue).insert(
          SyncQueueCompanion.insert(
            id: id,
            entity: entity,
            operation: operation,
            recordId: Value(recordId),
            payload: jsonEncode(payload),
            conflictStrategy: Value(conflictStrategy?.label),
            priority: Value(priority),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    return id;
  }

  /// Fetches pending queue entries ordered by priority (desc) and
  /// creation time (asc), limited to [limit] entries.
  Future<List<SyncQueueData>> fetchPending({
    int limit = 20,
  }) async {
    final now = DateTime.now();
    final query = db.select(db.syncQueue)
      ..where(
        (u) =>
            u.status.equals('pending') &
            (u.nextRunAt.isNull() | u.nextRunAt.isSmallerOrEqualValue(now)),
      )
      ..orderBy([
        (u) => OrderingTerm(expression: u.priority, mode: OrderingMode.desc),
        (u) => OrderingTerm(expression: u.createdAt),
      ])
      ..limit(limit);

    return query.get();
  }

  /// Fetches all entries by status (for debugging / UI).
  Future<List<SyncQueueData>> fetchByStatus(SyncQueueStatus status) async {
    final query = db.select(db.syncQueue)
      ..where((u) => u.status.equals(status.label))
      ..orderBy([(u) => OrderingTerm(expression: u.createdAt)]);
    return query.get();
  }

  /// Marks an entry as processing (picked up by the sync engine).
  Future<void> markProcessing(String id) async {
    await (db.update(db.syncQueue)..where((u) => u.id.equals(id))).write(
      SyncQueueCompanion(
        status: const Value('processing'),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Marks an entry as completed and removes it from the queue.
  Future<void> markCompleted(String id) async {
    await (db.update(db.syncQueue)..where((u) => u.id.equals(id))).write(
      SyncQueueCompanion(
        status: const Value('completed'),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Marks an entry as failed with an error message. If the retry
  /// count hasn't exceeded [maxRetries], schedules a retry with
  /// exponential backoff. Otherwise, permanently marks as failed.
  Future<void> markFailed(String id, String error) async {
    final entry = await _fetchById(id);
    if (entry == null) return;

    final newRetryCount = entry.retryCount + 1;
    final isPermanent = newRetryCount >= maxRetries;

    await (db.update(db.syncQueue)..where((u) => u.id.equals(id))).write(
      SyncQueueCompanion(
        status: Value(isPermanent ? 'failed' : 'pending'),
        retryCount: Value(newRetryCount),
        attempts: Value(entry.attempts + 1),
        lastError: Value(error),
        nextRunAt: Value(
          isPermanent
              ? null
              : DateTime.now().add(_calculateBackoff(newRetryCount)),
        ),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Marks an entry as conflicted and creates a SyncConflicts record
  /// with the client and server payloads.
  Future<void> markConflict({
    required String queueEntryId,
    required Map<String, dynamic> serverPayload,
  }) async {
    final entry = await _fetchById(queueEntryId);
    if (entry == null) return;

    final conflictId = _generateUuid();
    final now = DateTime.now();

    await db.into(db.syncConflicts).insert(
          SyncConflictsCompanion.insert(
            id: conflictId,
            queueEntryId: queueEntryId,
            entity: entry.entity,
            recordId: Value(entry.recordId),
            clientPayload: entry.payload,
            serverPayload: jsonEncode(serverPayload),
            conflictStrategy: entry.conflictStrategy ?? 'server_wins',
            createdAt: Value(now),
          ),
        );

    await (db.update(db.syncQueue)..where((u) => u.id.equals(queueEntryId)))
        .write(
      SyncQueueCompanion(
        status: const Value('conflict'),
        updatedAt: Value(now),
      ),
    );
  }

  /// Resolves a conflict with the given resolution and payload.
  Future<void> resolveConflict({
    required String conflictId,
    required ConflictResolution resolution,
    Map<String, dynamic>? resolvedPayload,
  }) async {
    final now = DateTime.now();

    await (db.update(db.syncConflicts)..where((u) => u.id.equals(conflictId)))
        .write(
      SyncConflictsCompanion(
        resolution: Value(resolution.label),
        resolvedPayload: resolvedPayload != null
            ? Value(jsonEncode(resolvedPayload))
            : const Value.absent(),
        resolvedAt: Value(now),
      ),
    );

    // If the conflict has a resolved payload, re-enqueue the queue
    // entry with the resolved data.
    final conflict = await _fetchConflictById(conflictId);
    if (conflict != null && resolvedPayload != null) {
      await (db.update(db.syncQueue)
            ..where((u) => u.id.equals(conflict.queueEntryId)))
          .write(
        SyncQueueCompanion(
          status: const Value('pending'),
          payload: Value(jsonEncode(resolvedPayload)),
          nextRunAt: const Value(null),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Fetches all unresolved conflicts (resolution = 'pending').
  Future<List<SyncConflict>> fetchUnresolvedConflicts() async {
    final query = db.select(db.syncConflicts)
      ..where((u) => u.resolution.equals('pending'))
      ..orderBy([(u) => OrderingTerm(expression: u.createdAt)]);
    return query.get();
  }

  /// Cleans up completed entries older than [olderThan] and failed
  /// entries that have exceeded [maxRetries].
  Future<int> cleanup({
    Duration olderThan = const Duration(days: 7),
  }) async {
    final cutoff = DateTime.now().subtract(olderThan);

    final completedDeleted = await (db.delete(db.syncQueue)
          ..where(
            (u) =>
                u.status.equals('completed') &
                u.createdAt.isSmallerThanValue(cutoff),
          ))
        .go();

    final failedDeleted = await (db.delete(db.syncQueue)
          ..where(
            (u) =>
                u.status.equals('failed') &
                u.retryCount.isBiggerOrEqualValue(maxRetries) &
                u.createdAt.isSmallerThanValue(cutoff),
          ))
        .go();

    // Clean up resolved conflicts older than the cutoff.
    await (db.delete(db.syncConflicts)
          ..where(
            (u) =>
                u.resolution.isNotIn(['pending']) &
                u.createdAt.isSmallerThanValue(cutoff),
          ))
        .go();

    return completedDeleted + failedDeleted;
  }

  /// Returns the count of entries by status (for UI / debugging).
  Future<Map<SyncQueueStatus, int>> statusCounts() async {
    final counts = <SyncQueueStatus, int>{};
    for (final status in SyncQueueStatus.values) {
      final countQuery = db.selectOnly(db.syncQueue)
        ..addColumns([db.syncQueue.id.count()])
        ..where(db.syncQueue.status.equals(status.label));
      final row = await countQuery.getSingle();
      counts[status] = row.read(db.syncQueue.id.count()) ?? 0;
    }
    return counts;
  }

  /// Returns the total count of pending entries.
  Future<int> pendingCount() async {
    final now = DateTime.now();
    final query = db.selectOnly(db.syncQueue)
      ..addColumns([db.syncQueue.id.count()])
      ..where(
        db.syncQueue.status.equals('pending') &
            (db.syncQueue.nextRunAt.isNull() |
                db.syncQueue.nextRunAt.isSmallerOrEqualValue(now)),
      );
    final row = await query.getSingle();
    return row.read(db.syncQueue.id.count()) ?? 0;
  }

  Future<SyncQueueData?> _fetchById(String id) async {
    final query = db.select(db.syncQueue)..where((u) => u.id.equals(id));
    return query.getSingleOrNull();
  }

  Future<SyncConflict?> _fetchConflictById(String id) async {
    final query = db.select(db.syncConflicts)..where((u) => u.id.equals(id));
    return query.getSingleOrNull();
  }

  /// Calculates the exponential backoff delay for a given retry count.
  /// Uses the formula: min(minBackoff * 2^retryCount, maxBackoff)
  /// with jitter to avoid thundering herd.
  Duration _calculateBackoff(int retryCount) {
    final baseSeconds = minBackoff.inSeconds * (1 << retryCount);
    final cappedSeconds = min(baseSeconds, maxBackoff.inSeconds);
    // Add ±20% jitter
    final jitter = (Random().nextDouble() - 0.5) * 0.4 * cappedSeconds;
    final finalSeconds = (cappedSeconds + jitter).round();
    return Duration(seconds: finalSeconds.clamp(1, maxBackoff.inSeconds));
  }

  String _generateUuid() {
    final now = DateTime.now().microsecondsSinceEpoch;
    final random = Random(now).nextInt(0xFFFFFFFF);
    return '${now.toRadixString(16)}-${random.toRadixString(16).padLeft(8, '0')}';
  }
}

/// Provides a singleton [SyncQueueRepository].
final syncQueueRepositoryProvider = Provider<SyncQueueRepository>((ref) {
  return SyncQueueRepository(db: ref.read(databaseProvider));
});

/// Provides a [SyncQueueRepository] backed by an in-memory database
/// for testing.
final testSyncQueueRepositoryProvider = Provider<SyncQueueRepository>((ref) {
  return SyncQueueRepository(db: ref.read(testDatabaseProvider));
});

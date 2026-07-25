import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import 'sync_queue_repository.dart';

/// Service for detecting and resolving sync conflicts.
///
/// Implements 4 conflict resolution strategies:
/// - **last_write_wins**: The client payload always wins (overwrites
///   server). Used for low-stakes data like group posts.
/// - **server_wins**: The server payload always wins. Used for
///   authoritative data like job applications and event RSVPs.
/// - **merge**: Field-level merge — client fields that are newer
///   override server fields, but server-only fields are preserved.
///   Used for profile edits.
/// - **manual**: The conflict is recorded for manual resolution by
///   the user. Used for high-stakes data.
class ConflictResolutionService {
  ConflictResolutionService({required this.syncQueueRepo});

  final SyncQueueRepository syncQueueRepo;

  /// Detects if a conflict exists between the client payload and the
  /// server payload by comparing their `updated_at` timestamps.
  ///
  /// Returns `true` if the server's `updated_at` is newer than the
  /// client's `updated_at`, indicating the server has been modified
  /// since the client last synced.
  bool hasConflict({
    required Map<String, dynamic> clientPayload,
    required Map<String, dynamic> serverPayload,
  }) {
    final clientUpdatedAt = _parseDateTime(clientPayload['updated_at']);
    final serverUpdatedAt = _parseDateTime(serverPayload['updated_at']);

    // If either side has no updated_at, no version conflict can be
    // detected — treat as no conflict.
    if (clientUpdatedAt == null || serverUpdatedAt == null) {
      return false;
    }

    // Conflict if the server was updated after the client's version.
    return serverUpdatedAt.isAfter(clientUpdatedAt);
  }

  /// Resolves a conflict using the specified strategy.
  ///
  /// Returns the resolved payload, or null if the conflict requires
  /// manual resolution.
  Map<String, dynamic>? resolve({
    required ConflictStrategy strategy,
    required Map<String, dynamic> clientPayload,
    required Map<String, dynamic> serverPayload,
  }) {
    switch (strategy) {
      case ConflictStrategy.lastWriteWins:
        return _resolveLastWriteWins(clientPayload, serverPayload);
      case ConflictStrategy.serverWins:
        return _resolveServerWins(clientPayload, serverPayload);
      case ConflictStrategy.merge:
        return _resolveMerge(clientPayload, serverPayload);
      case ConflictStrategy.manual:
        return null; // Requires manual resolution
    }
  }

  /// Last-write-wins: client payload wins.
  Map<String, dynamic> _resolveLastWriteWins(
    Map<String, dynamic> clientPayload,
    Map<String, dynamic> serverPayload,
  ) {
    // Preserve the server's id and created_at, but use all client fields.
    final resolved = Map<String, dynamic>.from(serverPayload)
      ..addAll(clientPayload)
      ..['updated_at'] = DateTime.now().toIso8601String();
    return resolved;
  }

  /// Server-wins: server payload wins.
  Map<String, dynamic> _resolveServerWins(
    Map<String, dynamic> clientPayload,
    Map<String, dynamic> serverPayload,
  ) {
    // Use the server payload as-is.
    return Map<String, dynamic>.from(serverPayload);
  }

  /// Merge: field-level merge. Client fields override server fields
  /// only if the client field is non-null and non-empty. Server-only
  /// fields are preserved.
  Map<String, dynamic> _resolveMerge(
    Map<String, dynamic> clientPayload,
    Map<String, dynamic> serverPayload,
  ) {
    final resolved = Map<String, dynamic>.from(serverPayload);

    for (final entry in clientPayload.entries) {
      final key = entry.key;
      final clientValue = entry.value;

      // Skip system fields that should always come from server.
      if (key == 'id' || key == 'created_at') continue;

      // If the client has a non-null, non-empty value, use it.
      if (clientValue != null && clientValue.toString().isNotEmpty) {
        resolved[key] = clientValue;
      }
    }

    resolved['updated_at'] = DateTime.now().toIso8601String();
    return resolved;
  }

  /// Handles a conflict for a queue entry. Detects the conflict,
  /// applies the strategy, and either resolves it or records it for
  /// manual resolution.
  ///
  /// Returns `true` if the conflict was auto-resolved, `false` if it
  /// requires manual resolution.
  Future<bool> handleConflict({
    required SyncQueueData queueEntry,
    required Map<String, dynamic> serverPayload,
  }) async {
    final clientPayload = _decodePayload(queueEntry.payload);

    // Check if there's actually a conflict.
    if (!hasConflict(
      clientPayload: clientPayload,
      serverPayload: serverPayload,
    )) {
      // No conflict — the client payload can be applied directly.
      return true;
    }

    final strategy = ConflictStrategy.fromLabel(queueEntry.conflictStrategy);

    // If strategy is manual, record the conflict for manual resolution.
    if (strategy == ConflictStrategy.manual) {
      await syncQueueRepo.markConflict(
        queueEntryId: queueEntry.id,
        serverPayload: serverPayload,
      );
      return false;
    }

    // Auto-resolve using the strategy.
    final resolvedPayload = resolve(
      strategy: strategy,
      clientPayload: clientPayload,
      serverPayload: serverPayload,
    );

    if (resolvedPayload == null) {
      // Shouldn't happen for non-manual strategies, but record just in case.
      await syncQueueRepo.markConflict(
        queueEntryId: queueEntry.id,
        serverPayload: serverPayload,
      );
      return false;
    }

    // Record the conflict with the auto-resolution.
    await syncQueueRepo.markConflict(
      queueEntryId: queueEntry.id,
      serverPayload: serverPayload,
    );

    // Auto-resolve the conflict with the merged payload.
    // Fetch the conflict we just created and resolve it.
    final conflicts = await syncQueueRepo.fetchUnresolvedConflicts();
    final conflict = conflicts.firstWhere(
      (c) => c.queueEntryId == queueEntry.id,
      orElse: () => conflicts.last,
    );

    await syncQueueRepo.resolveConflict(
      conflictId: conflict.id,
      resolution: _resolutionForStrategy(strategy),
      resolvedPayload: resolvedPayload,
    );

    return true;
  }

  /// Maps a conflict strategy to its resolution label.
  ConflictResolution _resolutionForStrategy(ConflictStrategy strategy) {
    switch (strategy) {
      case ConflictStrategy.lastWriteWins:
        return ConflictResolution.client;
      case ConflictStrategy.serverWins:
        return ConflictResolution.server;
      case ConflictStrategy.merge:
        return ConflictResolution.merged;
      case ConflictStrategy.manual:
        return ConflictResolution.manual;
    }
  }

  Map<String, dynamic> _decodePayload(String payload) {
    try {
      return jsonDecode(payload) as Map<String, dynamic>;
    } on Exception {
      return <String, dynamic>{};
    }
  }

  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } on Exception {
        return null;
      }
    }
    return null;
  }
}

/// Provides a singleton [ConflictResolutionService].
final conflictResolutionServiceProvider = Provider<ConflictResolutionService>(
  (ref) {
    return ConflictResolutionService(
      syncQueueRepo: ref.read(syncQueueRepositoryProvider),
    );
  },
);

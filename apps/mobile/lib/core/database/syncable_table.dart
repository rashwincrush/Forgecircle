import 'package:drift/drift.dart';

/// Sync status values for offline-first row tracking.
///
/// - [synced]: Row matches the remote and has no pending local changes.
/// - [pending]: Row was created/updated locally and is waiting to be pushed
///   to Supabase via the sync queue.
/// - [conflict]: A push attempt detected a remote version mismatch and
///   needs manual or automated conflict resolution.
enum SyncStatus {
  synced,
  pending,
  conflict;

  /// The string stored in the database column.
  String get value => name;

  /// Parse a stored string back to a [SyncStatus].
  static SyncStatus fromString(String? value) {
    return switch (value) {
      'synced' => SyncStatus.synced,
      'pending' => SyncStatus.pending,
      'conflict' => SyncStatus.conflict,
      _ => SyncStatus.synced,
    };
  }
}

/// A table mixin that adds the standard sync-metadata columns needed by
/// every table that participates in offline sync.
///
/// Tables that mix this in get:
/// - [version]: an integer optimistic-concurrency counter that mirrors
///   the remote row version. Incremented on every local mutation and
///   compared against the remote version on push to detect conflicts.
/// - [syncStatus]: the current [SyncStatus] of the row.
/// - [deletedAt]: a soft-delete timestamp. When non-null the row is
///   considered deleted locally; the deletion is propagated to the
///   remote on the next sync cycle and the row can then be purged.
///
/// Usage:
/// ```dart
/// class Jobs extends Table with SyncableTable {
///   TextColumn get id => text()();
///   // ... domain columns ...
///   @override
///   Set<Column> get primaryKey => {id};
/// }
/// ```
mixin SyncableTable on Table {
  /// Optimistic-concurrency version counter. Defaults to 1.
  IntColumn get version => integer().withDefault(const Constant(1))();

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();

  /// Soft-delete timestamp. `null` means the row is active.
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

import 'package:drift/drift.dart';

/// Tracks the last successful sync timestamp per table/entity.
/// Used by the sync engine to perform incremental pulls from Supabase.
///
/// Note: the column is named `entity` (not `entityName`) to avoid clashing
/// with drift's `TableInfo.entityName` getter.
class SyncMetadata extends Table {
  TextColumn get entity => text()(); // e.g. 'jobs', 'events', 'profiles'
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get lastSyncedCursor =>
      text().nullable()(); // opaque cursor (e.g. updated_at)

  @override
  Set<Column> get primaryKey => {entity};
}

/// Outbox of offline write operations that need to be replayed to Supabase
/// when connectivity is restored. Each row represents a single mutation
/// (insert/update/delete) against a remote table.
class SyncQueue extends Table {
  TextColumn get id => text()(); // client-generated UUID
  TextColumn get entity => text()(); // target table name
  TextColumn get operation => text()(); // 'insert' | 'update' | 'delete'
  TextColumn get recordId => text().nullable()(); // PK of affected row
  TextColumn get payload => text()(); // JSON-encoded row data
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

import 'package:drift/drift.dart';

import '../syncable_table.dart';

/// Local cache of notifications for offline read.
/// Mirrors a subset of `public.notifications`.
class Notifications extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get type =>
      text().nullable()(); // e.g. 'job_application', 'event', 'message'
  TextColumn get title => text().nullable()();
  TextColumn get body => text().nullable()();
  TextColumn get linkUrl => text().nullable()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

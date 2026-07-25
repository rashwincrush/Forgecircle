import 'package:drift/drift.dart';

import '../syncable_table.dart';

/// Local cache of mentors (directory).
/// Mirrors a subset of `public.mentors`.
class Mentors extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get profileId => text().nullable()();
  TextColumn get expertise => text().nullable()(); // comma-separated
  TextColumn get bio => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get tenantId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of the authenticated user's mentorship relationships.
/// Mirrors a subset of `public.mentorship_relationships`.
class MentorshipRelationships extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get mentorId => text().nullable()();
  TextColumn get menteeId => text().nullable()();
  TextColumn get status => text().withDefault(
        const Constant('pending'),
      )(); // pending|active|completed|declined
  TextColumn get topics => text().nullable()(); // comma-separated
  DateTimeColumn get startDate => dateTime().nullable()();
  DateTimeColumn get endDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

import 'package:drift/drift.dart';

import '../syncable_table.dart';

/// Local cache of companies (CRM).
/// Mirrors a subset of `public.companies`.
class Companies extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get name => text().nullable()();
  TextColumn get industry => text().nullable()();
  TextColumn get location => text().nullable()();
  TextColumn get website => text().nullable()();
  TextColumn get linkedinUrl => text().nullable()();
  TextColumn get logoUrl => text().nullable()();
  TextColumn get verificationStatus => text().nullable()();
  TextColumn get relationshipStatus => text().nullable()();
  TextColumn get createdBy => text().nullable()();
  BoolColumn get isPublic => boolean().withDefault(const Constant(true))();
  TextColumn get tenantId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of placement drives.
/// Mirrors a subset of `public.placement_drives`.
class PlacementDrives extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get companyId => text().nullable()();
  TextColumn get title => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('scheduled'))();
  DateTimeColumn get driveDate => dateTime().nullable()();
  TextColumn get location => text().nullable()();
  IntColumn get eligibleCount => integer().withDefault(const Constant(0))();
  IntColumn get placedCount => integer().withDefault(const Constant(0))();
  TextColumn get tenantId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of alumni giving contributions.
/// Mirrors a subset of `public.alumni_giving_contributions`.
class AlumniGivingContributions extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get campaignId => text().nullable()();
  TextColumn get amount => text().nullable()(); // stored as decimal string
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get paymentMethod => text().nullable()();
  DateTimeColumn get contributedAt => dateTime().nullable()();
  TextColumn get tenantId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

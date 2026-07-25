import 'package:drift/drift.dart';

import '../syncable_table.dart';

/// Local cache of the authenticated user's profile and directory profiles.
///
/// Mirrors a subset of `public.profiles` from Supabase. Only fields needed for
/// offline display and directory browsing are cached locally.
class Profiles extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get email => text()();
  TextColumn get firstName => text().nullable()();
  TextColumn get lastName => text().nullable()();
  TextColumn get fullName => text().nullable()();
  TextColumn get avatarUrl => text().nullable()();
  IntColumn get graduationYear => integer().nullable()();
  TextColumn get degree => text().nullable()();
  TextColumn get major => text().nullable()();
  TextColumn get currentCompany => text().nullable()();
  TextColumn get currentPosition => text().nullable()();
  TextColumn get location => text().nullable()();
  TextColumn get bio => text().nullable()();
  TextColumn get linkedinUrl => text().nullable()();
  TextColumn get websiteUrl => text().nullable()();
  BoolColumn get isVerified => boolean().withDefault(const Constant(false))();
  BoolColumn get isMentor => boolean().withDefault(const Constant(false))();
  TextColumn get mentorTopics => text().nullable()(); // comma-separated
  TextColumn get mentorStatus =>
      text().withDefault(const Constant('pending'))();
  TextColumn get department => text().nullable()();
  TextColumn get skills => text().nullable()(); // JSON array as string
  TextColumn get accountType => text().nullable()();
  TextColumn get tenantId => text().nullable()();
  TextColumn get preferredLocale => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of tenant (institution) metadata.
/// Mirrors a subset of `public.tenants`.
class Tenants extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get slug => text()();
  TextColumn get name => text()();
  TextColumn get domain => text().nullable()();
  TextColumn get logoUrl => text().nullable()();
  TextColumn get primaryColor =>
      text().withDefault(const Constant('#2563EB'))();
  TextColumn get plan => text().withDefault(const Constant('starter'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get settings => text().nullable()(); // JSON as string
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

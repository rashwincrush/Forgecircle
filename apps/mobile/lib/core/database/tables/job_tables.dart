import 'package:drift/drift.dart';

import '../syncable_table.dart';

/// Local cache of job listings.
/// Mirrors a subset of `public.jobs`.
class Jobs extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get companyName => text().nullable()();
  TextColumn get location => text()();
  TextColumn get jobType => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get requirements => text().nullable()();
  TextColumn get salaryRange => text().nullable()();
  TextColumn get applicationUrl => text().nullable()();
  TextColumn get contactEmail => text().nullable()();
  DateTimeColumn get expiresAt => dateTime().nullable()();
  TextColumn get postedBy => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get isApproved => boolean().withDefault(const Constant(false))();
  TextColumn get approvalStatus =>
      text().withDefault(const Constant('pending'))();
  TextColumn get industry => text().nullable()();
  TextColumn get experienceLevel => text().nullable()();
  TextColumn get educationRequired => text().nullable()();
  TextColumn get tenantId => text().nullable()();
  DateTimeColumn get deadline => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isBookmarked => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of the authenticated user's job applications.
/// Mirrors a subset of `public.job_applications`.
class JobApplications extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get jobId => text().nullable()();
  TextColumn get applicantId => text().nullable()();
  TextColumn get resumeUrl => text().nullable()();
  TextColumn get coverLetter => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('submitted'))();
  TextColumn get placementStatus =>
      text().withDefault(const Constant('applied'))();
  TextColumn get rejectionReason => text().nullable()();
  DateTimeColumn get interviewScheduledAt => dateTime().nullable()();
  TextColumn get tenantId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get lastStatusChangedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

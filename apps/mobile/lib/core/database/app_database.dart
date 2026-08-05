import 'package:drift/drift.dart';

import 'tables/company_tables.dart';
import 'tables/job_tables.dart';
import 'tables/mentorship_tables.dart';
import 'tables/notification_tables.dart';
import 'tables/profile_tables.dart';
import 'tables/social_tables.dart';
import 'tables/sync_tables.dart';

part 'app_database.g.dart';

/// ForgeCircle local offline database.
///
/// Caches core user-facing entities from Supabase for offline read access and
/// queues offline writes in [SyncQueue] for later replay. The schema covers
/// profiles, tenants, jobs, job applications, events, groups, connections,
/// direct messages, mentors, mentorship relationships, notifications, and
/// sync bookkeeping.
///
/// All syncable tables mix in `SyncableTable` which adds `version`,
/// `sync_status`, and `deleted_at` columns for offline sync tracking.
///
/// Generated code is produced by `dart run build_runner build` via `drift_dev`.
@DriftDatabase(
  tables: [
    Profiles,
    Tenants,
    Jobs,
    JobApplications,
    Events,
    Groups,
    GroupPosts,
    Connections,
    DmMessages,
    Mentors,
    MentorshipRelationships,
    Notifications,
    Companies,
    PlacementDrives,
    AlumniGivingContributions,
    SyncMetadata,
    SyncQueue,
    SyncConflicts,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Production constructor — accepts a pre-built `QueryExecutor`
  /// (typically from `openEncryptedConnection` or
  /// `openUnencryptedConnection` in `database_connection.dart`).
  AppDatabase(super.e);

  /// Constructor for tests — accepts an in-memory [QueryExecutor].
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
        // Seed sync metadata rows for every cached entity.
        const entities = [
          'profiles',
          'tenants',
          'jobs',
          'job_applications',
          'events',
          'groups',
          'connections',
          'dm_messages',
          'mentors',
          'mentorship_relationships',
          'notifications',
        ];
        await batch((b) {
          for (final name in entities) {
            b.insert(syncMetadata, SyncMetadataCompanion.insert(entity: name));
          }
        });
      },
      beforeOpen: (details) async {
        // Enable foreign keys and WAL mode for better concurrent read perf.
        await customStatement('PRAGMA foreign_keys = ON;');
        await customStatement('PRAGMA journal_mode = WAL;');
      },
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          // v2: add sync-metadata columns (version, sync_status, deleted_at)
          // to all syncable tables via the SyncableTable mixin.
          await m.addColumn(profiles, profiles.version);
          await m.addColumn(profiles, profiles.syncStatus);
          await m.addColumn(profiles, profiles.deletedAt);

          await m.addColumn(tenants, tenants.version);
          await m.addColumn(tenants, tenants.syncStatus);
          await m.addColumn(tenants, tenants.deletedAt);

          await m.addColumn(jobs, jobs.version);
          await m.addColumn(jobs, jobs.syncStatus);
          await m.addColumn(jobs, jobs.deletedAt);

          await m.addColumn(jobApplications, jobApplications.version);
          await m.addColumn(jobApplications, jobApplications.syncStatus);
          await m.addColumn(jobApplications, jobApplications.deletedAt);

          await m.addColumn(events, events.version);
          await m.addColumn(events, events.syncStatus);
          await m.addColumn(events, events.deletedAt);

          await m.addColumn(groups, groups.version);
          await m.addColumn(groups, groups.syncStatus);
          await m.addColumn(groups, groups.deletedAt);

          await m.addColumn(connections, connections.version);
          await m.addColumn(connections, connections.syncStatus);
          await m.addColumn(connections, connections.deletedAt);

          await m.addColumn(dmMessages, dmMessages.version);
          await m.addColumn(dmMessages, dmMessages.syncStatus);
          await m.addColumn(dmMessages, dmMessages.deletedAt);

          await m.addColumn(mentors, mentors.version);
          await m.addColumn(mentors, mentors.syncStatus);
          await m.addColumn(mentors, mentors.deletedAt);

          await m.addColumn(
            mentorshipRelationships,
            mentorshipRelationships.version,
          );
          await m.addColumn(
            mentorshipRelationships,
            mentorshipRelationships.syncStatus,
          );
          await m.addColumn(
            mentorshipRelationships,
            mentorshipRelationships.deletedAt,
          );

          await m.addColumn(notifications, notifications.version);
          await m.addColumn(notifications, notifications.syncStatus);
          await m.addColumn(notifications, notifications.deletedAt);
        }
        if (from < 3) {
          // v3: add is_bookmarked column to jobs for local bookmarking.
          await m.addColumn(jobs, jobs.isBookmarked);
        }
        if (from < 4) {
          // v4: add GroupPosts table for group post feed cache.
          await m.createTable(groupPosts);
        }
        if (from < 5) {
          // v5: extend SyncQueue with status/retryCount/nextRunAt/
          // conflictStrategy/priority columns and add SyncConflicts
          // table for conflict resolution.
          await m.addColumn(syncQueue, syncQueue.status);
          await m.addColumn(syncQueue, syncQueue.retryCount);
          await m.addColumn(syncQueue, syncQueue.nextRunAt);
          await m.addColumn(syncQueue, syncQueue.conflictStrategy);
          await m.addColumn(syncQueue, syncQueue.priority);
          await m.createTable(syncConflicts);
        }
      },
    );
  }
}

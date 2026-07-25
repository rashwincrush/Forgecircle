import 'package:drift/drift.dart';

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
/// Generated code is produced by `dart run build_runner build` via `drift_dev`.
@DriftDatabase(
  tables: [
    Profiles,
    Tenants,
    Jobs,
    JobApplications,
    Events,
    Groups,
    Connections,
    DmMessages,
    Mentors,
    MentorshipRelationships,
    Notifications,
    SyncMetadata,
    SyncQueue,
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
  int get schemaVersion => 1;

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
    );
  }
}

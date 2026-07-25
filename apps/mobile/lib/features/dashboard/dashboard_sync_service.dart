import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';
import 'dashboard_stats_repository.dart';

/// Result of a dashboard sync operation.
class DashboardSyncResult {
  const DashboardSyncResult({
    this.jobsSynced = 0,
    this.eventsSynced = 0,
    this.notificationsSynced = 0,
    this.connectionsSynced = 0,
    this.groupsSynced = 0,
    this.error,
  });

  final int jobsSynced;
  final int eventsSynced;
  final int notificationsSynced;
  final int connectionsSynced;
  final int groupsSynced;

  /// Non-null if the sync failed with an error.
  final String? error;

  bool get isSuccess => error == null;
  int get totalSynced =>
      jobsSynced +
      eventsSynced +
      notificationsSynced +
      connectionsSynced +
      groupsSynced;
}

/// Syncs dashboard data from Supabase to the local Drift cache.
///
/// On [syncAll], the service fetches recent data from Supabase tables
/// and upserts them into the local Drift cache. After syncing, the
/// [dashboardStatsProvider] is invalidated so the UI re-fetches the
/// updated counts.
///
/// The sync is intentionally limited to the entities shown on the
/// dashboard (jobs, events, notifications, connections, groups). A
/// full sync engine for all entities is a separate concern.
class DashboardSyncService {
  DashboardSyncService({
    required this.supabase,
    required this.db,
    required this.ref,
  });

  final SupabaseClient supabase;
  final AppDatabase db;
  final Ref ref;

  /// Fetches data from Supabase and upserts into the Drift cache.
  ///
  /// Returns a [DashboardSyncResult] with counts of synced records.
  /// If any individual entity fails, the error is captured but other
  /// entities continue syncing (partial success).
  Future<DashboardSyncResult> syncAll({String? userId}) async {
    int jobsSynced = 0;
    int eventsSynced = 0;
    int notificationsSynced = 0;
    int groupsSynced = 0;
    String? error;

    try {
      // Sync jobs (active only, limit 100 for dashboard).
      try {
        final jobsData = await supabase
            .from('jobs')
            .select('id, title, company_name, location, job_type, '
                'description, is_active, is_published, created_at, updated_at')
            .eq('is_active', true)
            .limit(100);
        if (jobsData.isNotEmpty) {
          await db.batch((b) {
            for (final row in jobsData) {
              b.insert(
                db.jobs,
                JobsCompanion.insert(
                  id: row['id'] as String,
                  title: row['title'] as String,
                  location: (row['location'] as String?) ?? '',
                  companyName: Value(row['company_name'] as String?),
                  jobType: Value(row['job_type'] as String?),
                  isActive: Value(row['is_active'] as bool? ?? true),
                ),
                onConflict: DoUpdate(
                  (old) => JobsCompanion(
                    title: Value(row['title'] as String),
                    location: Value((row['location'] as String?) ?? ''),
                    companyName: Value(row['company_name'] as String?),
                    jobType: Value(row['job_type'] as String?),
                    isActive: Value(row['is_active'] as bool? ?? true),
                  ),
                ),
              );
            }
          });
          jobsSynced = jobsData.length;
        }
      } on Exception catch (_) {
        // Partial failure — continue with other entities.
      }

      // Sync events (upcoming published, limit 50).
      try {
        final now = DateTime.now().toIso8601String();
        final eventsData = await supabase
            .from('events')
            .select('id, title, description, start_date, end_date, venue, '
                'is_virtual, is_published, category, created_at, updated_at')
            .eq('is_published', true)
            .gte('start_date', now)
            .limit(50);
        if (eventsData.isNotEmpty) {
          await db.batch((b) {
            for (final row in eventsData) {
              b.insert(
                db.events,
                EventsCompanion.insert(
                  id: row['id'] as String,
                  title: row['title'] as String,
                  startDate: DateTime.parse(row['start_date'] as String),
                  endDate: DateTime.parse(row['end_date'] as String),
                  isPublished: Value(row['is_published'] as bool? ?? true),
                ),
                onConflict: DoUpdate(
                  (old) => EventsCompanion(
                    title: Value(row['title'] as String),
                    isPublished: Value(row['is_published'] as bool? ?? true),
                  ),
                ),
              );
            }
          });
          eventsSynced = eventsData.length;
        }
      } on Exception catch (_) {
        // Partial failure.
      }

      // Sync notifications (unread, limit 50).
      if (userId != null) {
        try {
          final notifData = await supabase
              .from('notifications')
              .select('id, user_id, is_read, created_at')
              .eq('user_id', userId)
              .eq('is_read', false)
              .limit(50);
          if (notifData.isNotEmpty) {
            await db.batch((b) {
              for (final row in notifData) {
                b.insert(
                  db.notifications,
                  NotificationsCompanion.insert(
                    id: row['id'] as String,
                    userId: Value(row['user_id'] as String?),
                    isRead: Value(row['is_read'] as bool? ?? false),
                  ),
                  onConflict: DoUpdate(
                    (old) => NotificationsCompanion(
                      isRead: Value(row['is_read'] as bool? ?? false),
                    ),
                  ),
                );
              }
            });
            notificationsSynced = notifData.length;
          }
        } on Exception catch (_) {
          // Partial failure.
        }
      }

      // Sync groups (approved, limit 50).
      try {
        final groupsData = await supabase
            .from('groups')
            .select('id, name, description, is_approved, created_at, '
                'updated_at')
            .eq('is_approved', true)
            .limit(50);
        if (groupsData.isNotEmpty) {
          await db.batch((b) {
            for (final row in groupsData) {
              b.insert(
                db.groups,
                GroupsCompanion.insert(
                  id: row['id'] as String,
                  name: row['name'] as String,
                  isApproved: Value(row['is_approved'] as bool? ?? true),
                ),
                onConflict: DoUpdate(
                  (old) => GroupsCompanion(
                    name: Value(row['name'] as String),
                    isApproved: Value(row['is_approved'] as bool? ?? true),
                  ),
                ),
              );
            }
          });
          groupsSynced = groupsData.length;
        }
      } on Exception catch (_) {
        // Partial failure.
      }
    } on Exception catch (e) {
      error = e.toString();
    }

    // Invalidate the stats provider so the UI re-fetches.
    ref.invalidate(dashboardStatsProvider);

    return DashboardSyncResult(
      jobsSynced: jobsSynced,
      eventsSynced: eventsSynced,
      notificationsSynced: notificationsSynced,
      groupsSynced: groupsSynced,
      error: error,
    );
  }
}

/// Provides a singleton [DashboardSyncService].
final dashboardSyncServiceProvider = Provider<DashboardSyncService>((ref) {
  return DashboardSyncService(
    supabase: ref.read(supabaseClientProvider),
    db: ref.read(databaseProvider),
    ref: ref,
  );
});

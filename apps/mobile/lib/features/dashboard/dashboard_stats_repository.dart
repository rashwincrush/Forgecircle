import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Aggregated counts shown on the dashboard quick-stats row.
class DashboardStats {
  const DashboardStats({
    this.jobs = 0,
    this.events = 0,
    this.notifications = 0,
    this.connections = 0,
    this.groups = 0,
    this.applications = 0,
    this.mentors = 0,
  });

  /// Active (non-deleted, published) job postings.
  final int jobs;

  /// Upcoming published events.
  final int events;

  /// Unread notifications for the current user.
  final int notifications;

  /// Accepted connections for the current user.
  final int connections;

  /// Approved groups.
  final int groups;

  /// Job applications submitted by the current user.
  final int applications;

  /// Available mentors.
  final int mentors;

  /// Returns true when all counts are zero (empty state).
  bool get isEmpty =>
      jobs == 0 &&
      events == 0 &&
      notifications == 0 &&
      connections == 0 &&
      groups == 0 &&
      applications == 0 &&
      mentors == 0;

  @override
  String toString() =>
      'DashboardStats(jobs=$jobs, events=$events, notifications=$notifications, '
      'connections=$connections, groups=$groups, applications=$applications, '
      'mentors=$mentors)';
}

/// Repository that queries the local Drift cache for dashboard stats.
///
/// All counts exclude soft-deleted rows (deleted_at IS NULL). Event and
/// job counts also filter on the published/active flag where applicable.
///
/// The repository is intentionally simple — it runs count queries
/// against the local cache. When the sync engine populates the cache
/// (CIRCLE-407), these counts will reflect the latest synced data.
class DashboardStatsRepository {
  DashboardStatsRepository(this._db);

  final AppDatabase _db;

  /// Fetches all dashboard stats in a single round of parallel queries.
  Future<DashboardStats> fetchStats({String? userId}) async {
    final results = await Future.wait([
      _countActiveJobs(),
      _countUpcomingEvents(),
      _countUnreadNotifications(userId),
      _countConnections(userId),
      _countApprovedGroups(),
      _countApplications(userId),
      _countMentors(),
    ]);

    return DashboardStats(
      jobs: results[0],
      events: results[1],
      notifications: results[2],
      connections: results[3],
      groups: results[4],
      applications: results[5],
      mentors: results[6],
    );
  }

  Future<int> _countActiveJobs() async {
    final query = _db.selectOnly(_db.jobs)
      ..addColumns([_db.jobs.id.count()])
      ..where(_db.jobs.deletedAt.isNull() & _db.jobs.isActive.equals(true));
    final row = await query.getSingle();
    return row.read(_db.jobs.id.count()) ?? 0;
  }

  Future<int> _countUpcomingEvents() async {
    final now = DateTime.now();
    final query = _db.selectOnly(_db.events)
      ..addColumns([_db.events.id.count()])
      ..where(
        _db.events.deletedAt.isNull() &
            _db.events.isPublished.equals(true) &
            _db.events.startDate.isBiggerOrEqualValue(now),
      );
    final row = await query.getSingle();
    return row.read(_db.events.id.count()) ?? 0;
  }

  Future<int> _countUnreadNotifications(String? userId) async {
    final query = _db.selectOnly(_db.notifications)
      ..addColumns([_db.notifications.id.count()])
      ..where(
        _db.notifications.deletedAt.isNull() &
            _db.notifications.isRead.equals(false),
      );
    if (userId != null) {
      query.where(_db.notifications.userId.equals(userId));
    }
    final row = await query.getSingle();
    return row.read(_db.notifications.id.count()) ?? 0;
  }

  Future<int> _countConnections(String? userId) async {
    final query = _db.selectOnly(_db.connections)
      ..addColumns([_db.connections.id.count()])
      ..where(
        _db.connections.deletedAt.isNull() &
            _db.connections.status.equals('accepted'),
      );
    if (userId != null) {
      query.where(
        _db.connections.requesterId.equals(userId) |
            _db.connections.addresseeId.equals(userId),
      );
    }
    final row = await query.getSingle();
    return row.read(_db.connections.id.count()) ?? 0;
  }

  Future<int> _countApprovedGroups() async {
    final query = _db.selectOnly(_db.groups)
      ..addColumns([_db.groups.id.count()])
      ..where(
        _db.groups.deletedAt.isNull() & _db.groups.isApproved.equals(true),
      );
    final row = await query.getSingle();
    return row.read(_db.groups.id.count()) ?? 0;
  }

  Future<int> _countApplications(String? userId) async {
    final query = _db.selectOnly(_db.jobApplications)
      ..addColumns([_db.jobApplications.id.count()])
      ..where(_db.jobApplications.deletedAt.isNull());
    if (userId != null) {
      query.where(_db.jobApplications.applicantId.equals(userId));
    }
    final row = await query.getSingle();
    return row.read(_db.jobApplications.id.count()) ?? 0;
  }

  Future<int> _countMentors() async {
    final query = _db.selectOnly(_db.mentors)
      ..addColumns([_db.mentors.id.count()])
      ..where(
        _db.mentors.deletedAt.isNull() & _db.mentors.isActive.equals(true),
      );
    final row = await query.getSingle();
    return row.read(_db.mentors.id.count()) ?? 0;
  }
}

/// Provides a singleton [DashboardStatsRepository].
final dashboardStatsRepositoryProvider = Provider<DashboardStatsRepository>(
  (ref) {
    final db = ref.read(databaseProvider);
    return DashboardStatsRepository(db);
  },
);

/// Provides a singleton [DashboardStatsRepository] backed by an in-memory
/// database for testing.
final testDashboardStatsRepositoryProvider = Provider<DashboardStatsRepository>(
  (ref) {
    final db = ref.read(testDatabaseProvider);
    return DashboardStatsRepository(db);
  },
);

/// Async provider that fetches the current dashboard stats.
///
/// Refresh by invalidating this provider (e.g., after a sync completes
/// or when the user pulls to refresh).
final dashboardStatsProvider =
    FutureProvider.autoDispose<DashboardStats>((ref) async {
  final repo = ref.read(dashboardStatsRepositoryProvider);
  return repo.fetchStats();
});

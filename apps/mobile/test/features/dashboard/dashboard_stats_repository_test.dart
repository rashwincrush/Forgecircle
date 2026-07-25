import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/dashboard/dashboard_stats_repository.dart';

void main() {
  late AppDatabase db;
  late DashboardStatsRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = DashboardStatsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('DashboardStatsRepository', () {
    test('returns empty stats when database has no data', () async {
      final stats = await repo.fetchStats();

      expect(stats.jobs, 0);
      expect(stats.events, 0);
      expect(stats.notifications, 0);
      expect(stats.connections, 0);
      expect(stats.groups, 0);
      expect(stats.applications, 0);
      expect(stats.mentors, 0);
      expect(stats.isEmpty, isTrue);
    });

    test('counts active jobs correctly', () async {
      await db.into(db.jobs).insert(
            JobsCompanion.insert(
              id: 'job-1',
              title: 'Active Job 1',
              location: 'Remote',
              isActive: const Value(true),
            ),
          );
      await db.into(db.jobs).insert(
            JobsCompanion.insert(
              id: 'job-2',
              title: 'Active Job 2',
              location: 'Remote',
              isActive: const Value(true),
            ),
          );
      await db.into(db.jobs).insert(
            JobsCompanion.insert(
              id: 'job-3',
              title: 'Active Job 3',
              location: 'Remote',
              isActive: const Value(true),
            ),
          );
      await db.into(db.jobs).insert(
            JobsCompanion.insert(
              id: 'job-4',
              title: 'Inactive Job',
              location: 'Remote',
              isActive: const Value(false),
            ),
          );

      final stats = await repo.fetchStats();

      expect(stats.jobs, 3);
    });

    test('counts upcoming published events correctly', () async {
      final now = DateTime.now();
      await db.into(db.events).insert(
            EventsCompanion.insert(
              id: 'event-1',
              title: 'Future Event',
              startDate: now.add(const Duration(days: 1)),
              endDate: now.add(const Duration(days: 2)),
              isPublished: const Value(true),
            ),
          );
      await db.into(db.events).insert(
            EventsCompanion.insert(
              id: 'event-2',
              title: 'Past Event',
              startDate: now.subtract(const Duration(days: 2)),
              endDate: now.subtract(const Duration(days: 1)),
              isPublished: const Value(true),
            ),
          );
      await db.into(db.events).insert(
            EventsCompanion.insert(
              id: 'event-3',
              title: 'Unpublished Event',
              startDate: now.add(const Duration(days: 3)),
              endDate: now.add(const Duration(days: 4)),
              isPublished: const Value(false),
            ),
          );

      final stats = await repo.fetchStats();

      expect(stats.events, 1);
    });

    test('counts unread notifications correctly', () async {
      await db.into(db.notifications).insert(
            NotificationsCompanion.insert(
              id: 'notif-1',
              isRead: const Value(false),
            ),
          );
      await db.into(db.notifications).insert(
            NotificationsCompanion.insert(
              id: 'notif-2',
              isRead: const Value(true),
            ),
          );
      await db.into(db.notifications).insert(
            NotificationsCompanion.insert(
              id: 'notif-3',
              isRead: const Value(false),
            ),
          );

      final stats = await repo.fetchStats();

      expect(stats.notifications, 2);
    });

    test('counts accepted connections correctly', () async {
      await db.into(db.connections).insert(
            ConnectionsCompanion.insert(
              id: 'conn-1',
              status: const Value('accepted'),
            ),
          );
      await db.into(db.connections).insert(
            ConnectionsCompanion.insert(
              id: 'conn-2',
              status: const Value('pending'),
            ),
          );
      await db.into(db.connections).insert(
            ConnectionsCompanion.insert(
              id: 'conn-3',
              status: const Value('accepted'),
            ),
          );

      final stats = await repo.fetchStats();

      expect(stats.connections, 2);
    });

    test('counts approved groups correctly', () async {
      await db.into(db.groups).insert(
            GroupsCompanion.insert(
              id: 'group-1',
              name: 'Approved Group 1',
              isApproved: const Value(true),
            ),
          );
      await db.into(db.groups).insert(
            GroupsCompanion.insert(
              id: 'group-2',
              name: 'Unapproved Group',
              isApproved: const Value(false),
            ),
          );

      final stats = await repo.fetchStats();

      expect(stats.groups, 1);
    });

    test('counts active mentors correctly', () async {
      await db.into(db.mentors).insert(
            MentorsCompanion.insert(
              id: 'mentor-1',
              isActive: const Value(true),
            ),
          );
      await db.into(db.mentors).insert(
            MentorsCompanion.insert(
              id: 'mentor-2',
              isActive: const Value(false),
            ),
          );
      await db.into(db.mentors).insert(
            MentorsCompanion.insert(
              id: 'mentor-3',
              isActive: const Value(true),
            ),
          );

      final stats = await repo.fetchStats();

      expect(stats.mentors, 2);
    });

    test('counts applications for a specific user', () async {
      await db.into(db.jobApplications).insert(
            JobApplicationsCompanion.insert(
              id: 'app-1',
              applicantId: const Value('user-1'),
            ),
          );
      await db.into(db.jobApplications).insert(
            JobApplicationsCompanion.insert(
              id: 'app-2',
              applicantId: const Value('user-2'),
            ),
          );
      await db.into(db.jobApplications).insert(
            JobApplicationsCompanion.insert(
              id: 'app-3',
              applicantId: const Value('user-1'),
            ),
          );

      final statsForUser1 = await repo.fetchStats(userId: 'user-1');
      final statsForUser2 = await repo.fetchStats(userId: 'user-2');
      final statsAll = await repo.fetchStats();

      expect(statsForUser1.applications, 2);
      expect(statsForUser2.applications, 1);
      expect(statsAll.applications, 3);
    });

    test('excludes soft-deleted rows from all counts', () async {
      final now = DateTime.now();
      await db.into(db.jobs).insert(
            JobsCompanion.insert(
              id: 'job-active',
              title: 'Active',
              location: 'Remote',
              isActive: const Value(true),
            ),
          );
      await db.into(db.jobs).insert(
            JobsCompanion.insert(
              id: 'job-deleted',
              title: 'Deleted',
              location: 'Remote',
              isActive: const Value(true),
              deletedAt: Value(now),
            ),
          );

      final stats = await repo.fetchStats();

      expect(stats.jobs, 1);
    });
  });

  group('dashboardStatsProvider', () {
    test('fetches stats via provider', () async {
      final container = ProviderContainer(
        overrides: [
          testDashboardStatsRepositoryProvider.overrideWith((ref) {
            final testDb = AppDatabase.forTesting(NativeDatabase.memory());
            ref.onDispose(testDb.close);
            return DashboardStatsRepository(testDb);
          }),
          dashboardStatsRepositoryProvider.overrideWith((ref) {
            return ref.read(testDashboardStatsRepositoryProvider);
          }),
        ],
      );
      addTearDown(container.dispose);

      final future = container.read(dashboardStatsProvider.future);
      final stats = await future;

      expect(stats.isEmpty, isTrue);
    });
  });
}

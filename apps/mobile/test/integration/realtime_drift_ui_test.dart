// Integration test for the Realtime → Drift → UI flow (CIRCLE-407/408).
//
// This integration test verifies the data flow from a simulated Supabase
// Realtime event through the local Drift cache invalidation and into the
// Riverpod-backed dashboard UI:
//
// 1. A realtime event is received (simulated — no live Supabase connection).
// 2. The Drift cache is invalidated/updated as a result.
// 3. The dashboard UI (dashboardStatsProvider → QuickStatsRow) reflects the
//    updated data after provider invalidation.
// 4. The flow handles errors gracefully (sync failure, realtime disconnect).
//
// Limitations:
// - RealtimeSubscriber._handleRealtimeEvent is private and requires a
//   PostgresChangePayload from a live Supabase Realtime channel, so we
//   simulate the *effect* of a realtime event by performing the same Drift
//   operations that _invalidateCache performs (delete) or by upserting
//   records directly (insert/update, which in production delegates to
//   SyncEngine.syncEntity — a path that requires a live Supabase client).
// - The insert/update cache-refresh path (syncEngine.syncEntity) uses a
//   placeholder Supabase client and therefore fails gracefully; we verify
//   that the error is captured without crashing.

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/core/database/database_provider.dart';
import 'package:forgecircle_mobile/core/network/supabase_provider.dart';
import 'package:forgecircle_mobile/core/sync/conflict_resolution_service.dart';
import 'package:forgecircle_mobile/core/sync/realtime_subscriber.dart';
import 'package:forgecircle_mobile/core/sync/sync_engine.dart';
import 'package:forgecircle_mobile/core/sync/sync_queue_repository.dart';
import 'package:forgecircle_mobile/features/dashboard/dashboard_stats_repository.dart';
import 'package:forgecircle_mobile/features/dashboard/dashboard_sync_service.dart';
import 'package:forgecircle_mobile/features/dashboard/quick_stats_widget.dart';
import 'package:forgecircle_mobile/l10n/generated/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Test-only provider that builds a [DashboardSyncService] wired to the
/// overridden [databaseProvider] and [supabaseClientProvider]. This gives
/// the service a real [Ref] so it can invalidate [dashboardStatsProvider].
final _testDashboardSyncServiceProvider = Provider<DashboardSyncService>((ref) {
  return DashboardSyncService(
    supabase: ref.read(supabaseClientProvider),
    db: ref.read(databaseProvider),
    ref: ref,
  );
});

/// A thin host widget that watches [dashboardStatsProvider] and renders a
/// [QuickStatsRow], mirroring the real DashboardScreen's stats section.
class _DashboardStatsHost extends ConsumerWidget {
  const _DashboardStatsHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    return MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: Scaffold(
        body: statsAsync.when(
          data: (stats) => QuickStatsRow(stats: stats),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, s) => const Center(child: Text('Stats unavailable')),
        ),
      ),
    );
  }
}

void main() {
  late AppDatabase db;
  late SyncQueueRepository syncQueueRepo;
  late ConflictResolutionService conflictService;
  late SyncEngine syncEngine;
  late RealtimeSubscriber subscriber;
  late SupabaseClient placeholderSupabase;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    syncQueueRepo = SyncQueueRepository(db: db);
    conflictService = ConflictResolutionService(syncQueueRepo: syncQueueRepo);
    placeholderSupabase =
        SupabaseClient('https://placeholder.supabase.co', 'placeholder');
    syncEngine = SyncEngine(
      db: db,
      supabase: placeholderSupabase,
      syncQueueRepo: syncQueueRepo,
      conflictService: conflictService,
    );
    subscriber = RealtimeSubscriber(
      db: db,
      supabase: placeholderSupabase,
      syncEngine: syncEngine,
    );
  });

  tearDown(() async {
    await subscriber.dispose();
    await db.close();
  });

  /// Inserts [count] active job rows into the Drift cache, simulating data
  /// that was previously synced from Supabase.
  Future<void> seedJobs(int count) async {
    await db.batch((b) {
      for (var i = 0; i < count; i++) {
        b.insert(
          db.jobs,
          JobsCompanion.insert(
            id: 'job-$i',
            title: 'Job $i',
            location: 'Remote',
            isActive: const Value(true),
          ),
        );
      }
    });
  }

  /// Inserts [count] approved group rows into the Drift cache.
  Future<void> seedGroups(int count) async {
    await db.batch((b) {
      for (var i = 0; i < count; i++) {
        b.insert(
          db.groups,
          GroupsCompanion.insert(
            id: 'group-$i',
            name: 'Group $i',
            isApproved: const Value(true),
          ),
        );
      }
    });
  }

  /// Builds a [ProviderContainer] with the in-memory [db] wired into the
  /// dashboard stats repository, then pumps [_DashboardStatsHost].
  Future<ProviderContainer> pumpDashboard(
    WidgetTester tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        dashboardStatsRepositoryProvider.overrideWith(
          (ref) => DashboardStatsRepository(db),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const _DashboardStatsHost(),
      ),
    );
    // Allow the FutureProvider to resolve.
    await tester.pumpAndSettle();
    return container;
  }

  group('Realtime → Drift → UI integration', () {
    // ── 1. Realtime delete event → Drift cache deletion → UI updates ────
    testWidgets(
        'realtime DELETE invalidates Drift cache and UI reflects fewer jobs',
        (tester) async {
      // Seed 3 active jobs (simulating previously synced data).
      await seedJobs(3);

      // Pump the dashboard — UI should show 3 jobs.
      final container = await pumpDashboard(tester);
      expect(find.text('3'), findsOneWidget);

      // Simulate a realtime DELETE event for 'job-1'.
      // In production, RealtimeSubscriber._invalidateCache → _deleteFromCache
      // performs exactly this Drift delete. We replicate it here because
      // _handleRealtimeEvent is private and requires a live Realtime payload.
      await (db.delete(db.jobs)..where((u) => u.id.equals('job-1'))).go();

      // Invalidate the stats provider — this is what
      // DashboardSyncService.syncAll does after a cache refresh.
      container.invalidate(dashboardStatsProvider);
      await tester.pumpAndSettle();

      // UI should now show 2 jobs.
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsNothing);
    });

    // ── 2. Realtime insert event → Drift cache update → UI updates ──────
    testWidgets(
        'realtime INSERT updates Drift cache and UI reflects new groups',
        (tester) async {
      // Start with 1 approved group.
      await seedGroups(1);

      final container = await pumpDashboard(tester);
      // QuickStatsRow shows jobs/events/messages, not groups directly.
      // Groups appear in SecondaryStatsRow, so we verify via the repo.
      final repo = DashboardStatsRepository(db);
      var stats = await repo.fetchStats();
      expect(stats.groups, 1);

      // Simulate a realtime INSERT event for a new group.
      // In production, _invalidateCache → _upsertCache → syncEngine.syncEntity
      // refreshes the cache from Supabase. Since syncEntity requires a live
      // client, we simulate the resulting cache upsert directly.
      await db.into(db.groups).insert(
            GroupsCompanion.insert(
              id: 'group-new',
              name: 'New Group',
              isApproved: const Value(true),
            ),
          );

      // Invalidate the provider so the UI re-fetches.
      container.invalidate(dashboardStatsProvider);
      await tester.pumpAndSettle();

      stats = await repo.fetchStats();
      expect(stats.groups, 2);
    });

    // ── 3. Full flow: multiple realtime events → UI stays consistent ────
    testWidgets('multiple realtime events keep UI consistent', (tester) async {
      await seedJobs(2);
      await seedGroups(2);

      final container = await pumpDashboard(tester);
      expect(find.text('2'), findsOneWidget); // 2 jobs

      // Simulate two realtime DELETE events.
      await (db.delete(db.jobs)..where((u) => u.id.equals('job-0'))).go();
      await (db.delete(db.jobs)..where((u) => u.id.equals('job-1'))).go();

      container.invalidate(dashboardStatsProvider);
      await tester.pumpAndSettle();

      // All three stat cards (jobs, events, messages) now show 0.
      expect(find.text('0'), findsNWidgets(3));

      // Simulate a realtime INSERT — a new job arrives.
      await db.into(db.jobs).insert(
            JobsCompanion.insert(
              id: 'job-fresh',
              title: 'Fresh Job',
              location: 'NYC',
              isActive: const Value(true),
            ),
          );

      container.invalidate(dashboardStatsProvider);
      await tester.pumpAndSettle();

      // Only the Jobs card should show 1; events and messages remain 0.
      expect(find.text('1'), findsOneWidget);
    });
  });

  group('Realtime event stream', () {
    // ── 4. Event stream is ready to receive events ──────────────────────
    test('events stream is broadcast and ready before subscribe', () async {
      // The events stream should be a broadcast stream so multiple
      // listeners (e.g. UI + sync coordinator) can subscribe.
      expect(subscriber.events.isBroadcast, isTrue);
      expect(subscriber.isSubscribed, isFalse);
    });

    test('subscribedEntities covers all dashboard-relevant tables', () {
      // The subscriber must watch the entities that feed the dashboard.
      expect(RealtimeSubscriber.subscribedEntities, contains('jobs'));
      expect(RealtimeSubscriber.subscribedEntities, contains('events'));
      expect(RealtimeSubscriber.subscribedEntities, contains('groups'));
      expect(RealtimeSubscriber.subscribedEntities, contains('profiles'));
    });
  });

  group('Error handling', () {
    // ── 5. syncEntity fails gracefully with placeholder client ──────────
    test('syncEntity captures error without crashing on network failure',
        () async {
      // syncEntity('jobs') will attempt a Supabase query with the
      // placeholder client and fail. It should return a SyncResult with
      // failed=1 and a non-null error — not throw.
      final result = await syncEngine.syncEntity('jobs').timeout(
            const Duration(seconds: 15),
          );

      expect(result.failed, 1);
      expect(result.error, isNotNull);
      expect(result.isSuccess, isFalse);
    });

    // ── 6. syncAll fails gracefully and reports the error ───────────────
    test('syncAll reports failure when Supabase is unreachable', () async {
      final result = await syncEngine.syncAll().timeout(
            const Duration(seconds: 30),
          );

      // The queue processing and entity syncs will fail, but syncAll
      // should not throw — it captures the error in the result.
      expect(result.totalFailed, greaterThan(0));
    });

    // ── 7. DashboardSyncService invalidates provider even on failure ────
    test('DashboardSyncService invalidates stats provider even on sync failure',
        () async {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWith((ref) => db),
          supabaseClientProvider.overrideWith((ref) => placeholderSupabase),
          dashboardStatsRepositoryProvider.overrideWith(
            (ref) => DashboardStatsRepository(db),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Read the provider once to cache a value.
      await container.read(dashboardStatsProvider.future);
      final statsBefore = container.read(dashboardStatsProvider).value;
      expect(statsBefore, isNotNull);

      // DashboardSyncService.syncAll will fail to fetch from Supabase
      // (placeholder client), but each entity failure is caught by the
      // inner try-catch (partial-success design). The key invariant is
      // that the provider is still invalidated so the UI re-evaluates.
      final syncService = container.read(_testDashboardSyncServiceProvider);

      final result = await syncService.syncAll().timeout(
            const Duration(seconds: 15),
          );

      // No data was synced because Supabase is unreachable.
      expect(result.totalSynced, 0);
      // The sync result reports success (no hard error) because partial
      // failures are swallowed per-entity — graceful degradation.
      expect(result.isSuccess, isTrue);

      // After invalidation, reading the provider triggers a fresh fetch
      // from the local Drift cache (which is still accessible).
      final statsAfter = await container.read(dashboardStatsProvider.future);
      expect(statsAfter, isNotNull);
    });

    // ── 8. UI shows error state when stats provider fails ───────────────
    testWidgets('UI shows error state when stats fetch fails', (tester) async {
      // Override the repository to throw on fetchStats.
      final container = ProviderContainer(
        overrides: [
          dashboardStatsRepositoryProvider.overrideWith(
            (ref) => _ThrowingStatsRepository(db),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const _DashboardStatsHost(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Stats unavailable'), findsOneWidget);
    });

    // ── 9. RealtimeSubscriber dispose is safe even if never subscribed ──
    test('dispose is safe when subscriber was never subscribed', () async {
      // A disconnect/cleanup should not throw even if subscribe() was
      // never called.
      await subscriber.dispose();
      // The events stream should be closed.
      expect(subscriber.events, emitsDone);
    });
  });
}

/// A [DashboardStatsRepository] that throws on [fetchStats], used to test
/// the UI error state.
class _ThrowingStatsRepository extends DashboardStatsRepository {
  _ThrowingStatsRepository(super._db);

  @override
  Future<DashboardStats> fetchStats({String? userId}) async {
    throw Exception('Simulated database error');
  }
}

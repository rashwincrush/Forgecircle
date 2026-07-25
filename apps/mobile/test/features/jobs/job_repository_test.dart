import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/jobs/job_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late JobRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = JobRepository(
      db: db,
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('JobRepository.fetchPage', () {
    test('returns empty page when no jobs', () async {
      final page = await repo.fetchPage(filter: const JobFilter());

      expect(page.jobs, isEmpty);
      expect(page.hasMore, isFalse);
    });

    test('returns jobs ordered by createdAt descending', () async {
      final now = DateTime.now();
      await _insertJob(
        db,
        id: 'j1',
        title: 'Older Job',
        createdAt: now.subtract(const Duration(days: 2)),
      );
      await _insertJob(
        db,
        id: 'j2',
        title: 'Newer Job',
        createdAt: now,
      );

      final page = await repo.fetchPage(filter: const JobFilter());

      expect(page.jobs.length, 2);
      expect(page.jobs[0].title, 'Newer Job');
      expect(page.jobs[1].title, 'Older Job');
    });

    test('paginates correctly', () async {
      for (var i = 0; i < 5; i++) {
        await _insertJob(db, id: 'j$i', title: 'Job $i');
      }

      final page1 = await repo.fetchPage(
        filter: const JobFilter(),
        limit: 2,
      );
      expect(page1.jobs.length, 2);
      expect(page1.hasMore, isTrue);

      final page2 = await repo.fetchPage(
        filter: const JobFilter(),
        offset: 4,
        limit: 2,
      );
      expect(page2.jobs.length, 1);
      expect(page2.hasMore, isFalse);
    });

    test('filters by search query on title', () async {
      await _insertJob(db, id: 'j1', title: 'Software Engineer');
      await _insertJob(db, id: 'j2', title: 'Product Manager');

      final page = await repo.fetchPage(
        filter: const JobFilter(searchQuery: 'engineer'),
      );

      expect(page.jobs.length, 1);
      expect(page.jobs[0].title, 'Software Engineer');
    });

    test('filters by search query on company name', () async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Engineer',
        companyName: 'Google',
      );
      await _insertJob(
        db,
        id: 'j2',
        title: 'Engineer',
        companyName: 'Microsoft',
      );

      final page = await repo.fetchPage(
        filter: const JobFilter(searchQuery: 'google'),
      );

      expect(page.jobs.length, 1);
      expect(page.jobs[0].companyName, 'Google');
    });

    test('filters by job type', () async {
      await _insertJob(db, id: 'j1', title: 'Job 1', jobType: 'full_time');
      await _insertJob(db, id: 'j2', title: 'Job 2', jobType: 'part_time');

      final page = await repo.fetchPage(
        filter: const JobFilter(jobType: 'full_time'),
      );

      expect(page.jobs.length, 1);
      expect(page.jobs[0].title, 'Job 1');
    });

    test('filters by experience level', () async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Job 1',
        experienceLevel: 'senior',
      );
      await _insertJob(
        db,
        id: 'j2',
        title: 'Job 2',
        experienceLevel: 'entry',
      );

      final page = await repo.fetchPage(
        filter: const JobFilter(experienceLevel: 'senior'),
      );

      expect(page.jobs.length, 1);
      expect(page.jobs[0].title, 'Job 1');
    });

    test('excludes inactive jobs', () async {
      await _insertJob(db, id: 'j1', title: 'Active', isActive: true);
      await _insertJob(db, id: 'j2', title: 'Inactive', isActive: false);

      final page = await repo.fetchPage(filter: const JobFilter());

      expect(page.jobs.length, 1);
      expect(page.jobs[0].title, 'Active');
    });

    test('excludes soft-deleted jobs', () async {
      await _insertJob(db, id: 'j1', title: 'Active');
      await _insertJob(
        db,
        id: 'j2',
        title: 'Deleted',
        deletedAt: DateTime.now(),
      );

      final page = await repo.fetchPage(filter: const JobFilter());

      expect(page.jobs.length, 1);
      expect(page.jobs[0].title, 'Active');
    });
  });

  group('JobRepository.fetchById', () {
    test('returns job by id', () async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Software Engineer',
        description: 'Build amazing things',
      );

      final job = await repo.fetchById('j1');

      expect(job, isNotNull);
      expect(job!.title, 'Software Engineer');
      expect(job.description, 'Build amazing things');
    });

    test('returns null for non-existent id', () async {
      final job = await repo.fetchById('nonexistent');

      expect(job, isNull);
    });

    test('returns null for soft-deleted job', () async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Job',
        deletedAt: DateTime.now(),
      );

      final job = await repo.fetchById('j1');

      expect(job, isNull);
    });
  });

  group('JobRepository bookmarks', () {
    test('toggleBookmark adds bookmark', () async {
      await _insertJob(db, id: 'j1', title: 'Job 1');

      var job = await repo.fetchById('j1');
      expect(job!.isBookmarked, isFalse);

      await repo.toggleBookmark('j1');

      job = await repo.fetchById('j1');
      expect(job!.isBookmarked, isTrue);
    });

    test('toggleBookmark removes bookmark', () async {
      await _insertJob(db, id: 'j1', title: 'Job 1', isBookmarked: true);

      var job = await repo.fetchById('j1');
      expect(job!.isBookmarked, isTrue);

      await repo.toggleBookmark('j1');

      job = await repo.fetchById('j1');
      expect(job!.isBookmarked, isFalse);
    });

    test('setBookmark sets bookmark status', () async {
      await _insertJob(db, id: 'j1', title: 'Job 1');

      await repo.setBookmark('j1', bookmarked: true);
      var job = await repo.fetchById('j1');
      expect(job!.isBookmarked, isTrue);

      await repo.setBookmark('j1', bookmarked: false);
      job = await repo.fetchById('j1');
      expect(job!.isBookmarked, isFalse);
    });

    test('fetchBookmarkedIds returns only bookmarked job ids', () async {
      await _insertJob(db, id: 'j1', title: 'Job 1', isBookmarked: true);
      await _insertJob(db, id: 'j2', title: 'Job 2', isBookmarked: false);
      await _insertJob(db, id: 'j3', title: 'Job 3', isBookmarked: true);

      final ids = await repo.fetchBookmarkedIds();

      expect(ids, {'j1', 'j3'});
    });

    test('isBookmarkedOnly filter shows only bookmarked jobs', () async {
      await _insertJob(db, id: 'j1', title: 'Job 1', isBookmarked: true);
      await _insertJob(db, id: 'j2', title: 'Job 2', isBookmarked: false);

      final page = await repo.fetchPage(
        filter: const JobFilter(isBookmarkedOnly: true),
      );

      expect(page.jobs.length, 1);
      expect(page.jobs[0].title, 'Job 1');
    });
  });

  group('JobFilter', () {
    test('isEmpty returns true when no filters active', () {
      const filter = JobFilter();
      expect(filter.isEmpty, isTrue);
    });

    test('isEmpty returns false when search query is set', () {
      const filter = JobFilter(searchQuery: 'test');
      expect(filter.isEmpty, isFalse);
    });

    test('isEmpty returns false when isBookmarkedOnly is true', () {
      const filter = JobFilter(isBookmarkedOnly: true);
      expect(filter.isEmpty, isFalse);
    });

    test('copyWith preserves unchanged values', () {
      const filter = JobFilter(searchQuery: 'test', jobType: 'full_time');
      final updated = filter.copyWith(isBookmarkedOnly: true);

      expect(updated.searchQuery, 'test');
      expect(updated.jobType, 'full_time');
      expect(updated.isBookmarkedOnly, isTrue);
    });
  });
}

Future<void> _insertJob(
  AppDatabase db, {
  required String id,
  required String title,
  String? companyName,
  String? jobType,
  String? description,
  String? experienceLevel,
  bool? isActive,
  bool? isBookmarked,
  DateTime? createdAt,
  DateTime? deletedAt,
}) async {
  await db.into(db.jobs).insert(
        JobsCompanion.insert(
          id: id,
          title: title,
          location: 'Remote',
          companyName: Value(companyName),
          jobType: Value(jobType),
          description: Value(description),
          experienceLevel: Value(experienceLevel),
          isActive: Value(isActive ?? true),
          isBookmarked: Value(isBookmarked ?? false),
          createdAt: Value(createdAt),
          deletedAt: Value(deletedAt),
        ),
      );
}

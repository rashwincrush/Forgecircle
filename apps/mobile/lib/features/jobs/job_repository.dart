import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Filter criteria for the jobs list.
class JobFilter {
  const JobFilter({
    this.searchQuery,
    this.jobType,
    this.industry,
    this.experienceLevel,
    this.isBookmarkedOnly = false,
  });

  /// Text search across title, company name, location, description.
  final String? searchQuery;

  /// Filter by job type (full-time, part-time, contract, internship).
  final String? jobType;

  /// Filter by industry.
  final String? industry;

  /// Filter by experience level (entry, mid, senior, lead).
  final String? experienceLevel;

  /// Show only bookmarked jobs.
  final bool isBookmarkedOnly;

  /// Returns true if no filters are active.
  bool get isEmpty =>
      (searchQuery == null || searchQuery!.isEmpty) &&
      jobType == null &&
      industry == null &&
      experienceLevel == null &&
      !isBookmarkedOnly;

  JobFilter copyWith({
    String? searchQuery,
    String? jobType,
    String? industry,
    String? experienceLevel,
    bool? isBookmarkedOnly,
  }) {
    return JobFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      jobType: jobType ?? this.jobType,
      industry: industry ?? this.industry,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      isBookmarkedOnly: isBookmarkedOnly ?? this.isBookmarkedOnly,
    );
  }
}

/// A page of job results with pagination metadata.
class JobPage {
  const JobPage({
    required this.jobs,
    required this.hasMore,
    required this.nextOffset,
  });

  final List<Job> jobs;
  final bool hasMore;
  final int nextOffset;
}

/// Repository for browsing job listings.
///
/// Reads from the local Drift cache (populated by [syncJobs]) and
/// supports search, filter, pagination, and bookmarking.
/// Bookmarks are stored locally only (no Supabase sync) per CIRCLE-417.
class JobRepository {
  JobRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  /// Page size for pagination.
  static const int pageSize = 20;

  /// Fetches a page of jobs from the local cache.
  Future<JobPage> fetchPage({
    required JobFilter filter,
    int offset = 0,
    int limit = pageSize,
  }) async {
    final query = db.select(db.jobs)
      ..limit(limit, offset: offset)
      ..orderBy([
        (u) => OrderingTerm(
              expression: u.createdAt,
              mode: OrderingMode.desc,
            ),
      ])
      ..where((u) => u.deletedAt.isNull() & u.isActive.equals(true));

    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final q = '%${filter.searchQuery!}%';
      query.where(
        (u) =>
            u.title.like(q) |
            u.companyName.like(q) |
            u.location.like(q) |
            u.description.like(q),
      );
    }

    if (filter.jobType != null) {
      query.where((u) => u.jobType.equals(filter.jobType!));
    }

    if (filter.industry != null) {
      query.where((u) => u.industry.equals(filter.industry!));
    }

    if (filter.experienceLevel != null) {
      query.where((u) => u.experienceLevel.equals(filter.experienceLevel!));
    }

    if (filter.isBookmarkedOnly) {
      query.where((u) => u.isBookmarked.equals(true));
    }

    final results = await query.get();

    // Count total for pagination metadata.
    final countQuery = db.selectOnly(db.jobs)
      ..addColumns([db.jobs.id.count()])
      ..where(db.jobs.deletedAt.isNull() & db.jobs.isActive.equals(true));

    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final q = '%${filter.searchQuery!}%';
      countQuery.where(
        db.jobs.title.like(q) |
            db.jobs.companyName.like(q) |
            db.jobs.location.like(q) |
            db.jobs.description.like(q),
      );
    }
    if (filter.jobType != null) {
      countQuery.where(db.jobs.jobType.equals(filter.jobType!));
    }
    if (filter.industry != null) {
      countQuery.where(db.jobs.industry.equals(filter.industry!));
    }
    if (filter.experienceLevel != null) {
      countQuery.where(
        db.jobs.experienceLevel.equals(filter.experienceLevel!),
      );
    }
    if (filter.isBookmarkedOnly) {
      countQuery.where(db.jobs.isBookmarked.equals(true));
    }

    final countRow = await countQuery.getSingle();
    final totalCount = countRow.read(db.jobs.id.count()) ?? 0;
    final hasMore = offset + results.length < totalCount;

    return JobPage(
      jobs: results,
      hasMore: hasMore,
      nextOffset: offset + results.length,
    );
  }

  /// Fetches a single job by ID from the local cache.
  Future<Job?> fetchById(String id) async {
    final query = db.select(db.jobs)
      ..where((u) => u.id.equals(id) & u.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  /// Toggles the bookmark status of a job (local only).
  Future<void> toggleBookmark(String jobId) async {
    final job = await fetchById(jobId);
    if (job == null) return;
    await (db.update(db.jobs)..where((u) => u.id.equals(jobId))).write(
      JobsCompanion(isBookmarked: Value(!job.isBookmarked)),
    );
  }

  /// Sets the bookmark status of a job.
  Future<void> setBookmark(String jobId, {required bool bookmarked}) async {
    await (db.update(db.jobs)..where((u) => u.id.equals(jobId))).write(
      JobsCompanion(isBookmarked: Value(bookmarked)),
    );
  }

  /// Returns the IDs of all bookmarked jobs.
  Future<Set<String>> fetchBookmarkedIds() async {
    final query = db.selectOnly(db.jobs)
      ..addColumns([db.jobs.id])
      ..where(
        db.jobs.deletedAt.isNull() & db.jobs.isBookmarked.equals(true),
      );
    final rows = await query.get();
    return rows.map((r) => r.read(db.jobs.id)!).toSet();
  }

  /// Syncs jobs from Supabase to the local Drift cache.
  ///
  /// Fetches active jobs and upserts them into the cache. Returns
  /// the number of jobs synced.
  Future<int> syncJobs({int limit = 100, int offset = 0}) async {
    try {
      final data = await supabase
          .from('jobs')
          .select('id, title, company_name, location, job_type, description, '
              'requirements, salary_range, application_url, contact_email, '
              'expires_at, posted_by, is_active, is_approved, approval_status, '
              'industry, experience_level, education_required, tenant_id, '
              'deadline, created_at, updated_at')
          .eq('is_active', true)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      if (data.isEmpty) return 0;

      await db.batch((b) {
        for (final row in data) {
          b.insert(
            db.jobs,
            JobsCompanion.insert(
              id: row['id'] as String,
              title: row['title'] as String,
              location: (row['location'] as String?) ?? '',
              companyName: Value(row['company_name'] as String?),
              jobType: Value(row['job_type'] as String?),
              description: Value(row['description'] as String?),
              requirements: Value(row['requirements'] as String?),
              salaryRange: Value(row['salary_range'] as String?),
              applicationUrl: Value(row['application_url'] as String?),
              contactEmail: Value(row['contact_email'] as String?),
              expiresAt: Value(
                row['expires_at'] != null
                    ? DateTime.parse(row['expires_at'] as String)
                    : null,
              ),
              postedBy: Value(row['posted_by'] as String?),
              isActive: Value(row['is_active'] as bool? ?? true),
              isApproved: Value(row['is_approved'] as bool? ?? false),
              approvalStatus:
                  Value(row['approval_status'] as String? ?? 'pending'),
              industry: Value(row['industry'] as String?),
              experienceLevel: Value(row['experience_level'] as String?),
              educationRequired: Value(row['education_required'] as String?),
              tenantId: Value(row['tenant_id'] as String?),
              deadline: Value(
                row['deadline'] != null
                    ? DateTime.parse(row['deadline'] as String)
                    : null,
              ),
              createdAt: Value(
                row['created_at'] != null
                    ? DateTime.parse(row['created_at'] as String)
                    : null,
              ),
              updatedAt: Value(
                row['updated_at'] != null
                    ? DateTime.parse(row['updated_at'] as String)
                    : null,
              ),
            ),
            onConflict: DoUpdate(
              (old) => JobsCompanion(
                title: Value(row['title'] as String),
                location: Value((row['location'] as String?) ?? ''),
                companyName: Value(row['company_name'] as String?),
                jobType: Value(row['job_type'] as String?),
                description: Value(row['description'] as String?),
                requirements: Value(row['requirements'] as String?),
                salaryRange: Value(row['salary_range'] as String?),
                isActive: Value(row['is_active'] as bool? ?? true),
                industry: Value(row['industry'] as String?),
                experienceLevel: Value(row['experience_level'] as String?),
                updatedAt: Value(DateTime.now()),
              ),
            ),
          );
        }
      });

      return data.length;
    } on Exception {
      return 0;
    }
  }

  /// Creates a new job posting in Supabase.
  /// Returns the created job ID, or null on failure.
  Future<String?> createJob({
    required String title,
    required String description,
    String? companyName,
    String? location,
    String? jobType,
    String? salaryRange,
    String? requirements,
    String? industry,
    String? experienceLevel,
  }) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Not authenticated');
    try {
      final data = await supabase.from('jobs').insert({
        'title': title,
        'description': description,
        'company_name': companyName,
        'location': location,
        'job_type': jobType,
        'salary_range': salaryRange,
        'requirements': requirements,
        'industry': industry,
        'experience_level': experienceLevel,
        'posted_by': userId,
        'is_active': true,
        'is_published': true,
      }).select('id').single();
      return data['id'] as String?;
    } on Exception {
      return null;
    }
  }
}

/// Provides a singleton [JobRepository].
final jobRepositoryProvider = Provider<JobRepository>((ref) {
  return JobRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

/// Provides a [JobRepository] backed by an in-memory database for testing.
final testJobRepositoryProvider = Provider<JobRepository>((ref) {
  return JobRepository(
    db: ref.read(testDatabaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

/// Current job filter state.
final jobFilterProvider = StateProvider.autoDispose<JobFilter>((ref) {
  return const JobFilter();
});

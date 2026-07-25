import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Filter criteria for the directory list.
class DirectoryFilter {
  const DirectoryFilter({
    this.searchQuery,
    this.role,
    this.graduationYear,
    this.isMentorOnly = false,
    this.isVerifiedOnly = false,
  });

  /// Text search across name, email, company, position, location.
  final String? searchQuery;

  /// Filter by account type / role.
  final String? role;

  /// Filter by graduation year.
  final int? graduationYear;

  /// Show only mentors.
  final bool isMentorOnly;

  /// Show only verified profiles.
  final bool isVerifiedOnly;

  /// Returns true if no filters are active.
  bool get isEmpty =>
      (searchQuery == null || searchQuery!.isEmpty) &&
      role == null &&
      graduationYear == null &&
      !isMentorOnly &&
      !isVerifiedOnly;

  DirectoryFilter copyWith({
    String? searchQuery,
    String? role,
    int? graduationYear,
    bool? isMentorOnly,
    bool? isVerifiedOnly,
  }) {
    return DirectoryFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      role: role ?? this.role,
      graduationYear: graduationYear ?? this.graduationYear,
      isMentorOnly: isMentorOnly ?? this.isMentorOnly,
      isVerifiedOnly: isVerifiedOnly ?? this.isVerifiedOnly,
    );
  }
}

/// A page of profile results with pagination metadata.
class ProfilePage {
  const ProfilePage({
    required this.profiles,
    required this.hasMore,
    required this.nextOffset,
  });

  final List<Profile> profiles;
  final bool hasMore;
  final int nextOffset;
}

/// Repository for browsing the alumni/student directory.
///
/// Reads from the local Drift cache (populated by [syncProfiles]) and
/// supports search, filter, and pagination. The [syncProfiles] method
/// fetches data from Supabase and upserts into the cache.
class ProfileRepository {
  ProfileRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  /// Page size for pagination.
  static const int pageSize = 20;

  /// Fetches a page of profiles from the local cache, optionally
  /// filtered by [filter] and paginated by [offset].
  Future<ProfilePage> fetchPage({
    required DirectoryFilter filter,
    int offset = 0,
    int limit = pageSize,
  }) async {
    final query = db.select(db.profiles)
      ..limit(limit, offset: offset)
      ..orderBy([
        (u) => OrderingTerm(expression: u.fullName),
      ])
      // Apply soft-delete filter.
      ..where((u) => u.deletedAt.isNull());

    // Search query.
    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final q = '%${filter.searchQuery!}%';
      query.where(
        (u) =>
            u.fullName.like(q) |
            u.email.like(q) |
            u.currentCompany.like(q) |
            u.currentPosition.like(q) |
            u.location.like(q),
      );
    }

    // Role filter.
    if (filter.role != null) {
      query.where((u) => u.accountType.equals(filter.role!));
    }

    // Graduation year filter.
    if (filter.graduationYear != null) {
      query.where((u) => u.graduationYear.equals(filter.graduationYear!));
    }

    // Mentor-only filter.
    if (filter.isMentorOnly) {
      query.where((u) => u.isMentor.equals(true));
    }

    // Verified-only filter.
    if (filter.isVerifiedOnly) {
      query.where((u) => u.isVerified.equals(true));
    }

    final results = await query.get();

    // Check if there are more results.
    final countQuery = db.selectOnly(db.profiles)
      ..addColumns([db.profiles.id.count()])
      ..where(db.profiles.deletedAt.isNull());

    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final q = '%${filter.searchQuery!}%';
      countQuery.where(
        db.profiles.fullName.like(q) |
            db.profiles.email.like(q) |
            db.profiles.currentCompany.like(q) |
            db.profiles.currentPosition.like(q) |
            db.profiles.location.like(q),
      );
    }
    if (filter.role != null) {
      countQuery.where(db.profiles.accountType.equals(filter.role!));
    }
    if (filter.graduationYear != null) {
      countQuery.where(
        db.profiles.graduationYear.equals(filter.graduationYear!),
      );
    }
    if (filter.isMentorOnly) {
      countQuery.where(db.profiles.isMentor.equals(true));
    }
    if (filter.isVerifiedOnly) {
      countQuery.where(db.profiles.isVerified.equals(true));
    }

    final countRow = await countQuery.getSingle();
    final totalCount = countRow.read(db.profiles.id.count()) ?? 0;
    final hasMore = offset + results.length < totalCount;

    return ProfilePage(
      profiles: results,
      hasMore: hasMore,
      nextOffset: offset + results.length,
    );
  }

  /// Fetches a single profile by ID from the local cache.
  Future<Profile?> fetchById(String id) async {
    final query = db.select(db.profiles)
      ..where((u) => u.id.equals(id) & u.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  /// Syncs profiles from Supabase to the local Drift cache.
  ///
  /// Fetches a page of profiles from Supabase and upserts them into
  /// the local cache. Returns the number of profiles synced.
  Future<int> syncProfiles({int limit = 100, int offset = 0}) async {
    try {
      final data = await supabase
          .from('profiles')
          .select('id, email, first_name, last_name, full_name, avatar_url, '
              'graduation_year, degree, major, current_company, '
              'current_position, location, bio, linkedin_url, website_url, '
              'is_verified, is_mentor, mentor_topics, mentor_status, '
              'department, skills, account_type, tenant_id, created_at, '
              'updated_at')
          .order('full_name')
          .range(offset, offset + limit - 1);

      if (data.isEmpty) return 0;

      await db.batch((b) {
        for (final row in data) {
          b.insert(
            db.profiles,
            ProfilesCompanion.insert(
              id: row['id'] as String,
              email: row['email'] as String,
              firstName: Value(row['first_name'] as String?),
              lastName: Value(row['last_name'] as String?),
              fullName: Value(row['full_name'] as String?),
              avatarUrl: Value(row['avatar_url'] as String?),
              graduationYear: Value(row['graduation_year'] as int?),
              degree: Value(row['degree'] as String?),
              major: Value(row['major'] as String?),
              currentCompany: Value(row['current_company'] as String?),
              currentPosition: Value(row['current_position'] as String?),
              location: Value(row['location'] as String?),
              bio: Value(row['bio'] as String?),
              linkedinUrl: Value(row['linkedin_url'] as String?),
              websiteUrl: Value(row['website_url'] as String?),
              isVerified: Value(row['is_verified'] as bool? ?? false),
              isMentor: Value(row['is_mentor'] as bool? ?? false),
              mentorTopics: Value(row['mentor_topics'] as String?),
              mentorStatus: Value(row['mentor_status'] as String? ?? 'pending'),
              department: Value(row['department'] as String?),
              skills: Value(row['skills'] as String?),
              accountType: Value(row['account_type'] as String?),
              tenantId: Value(row['tenant_id'] as String?),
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
              (old) => ProfilesCompanion(
                email: Value(row['email'] as String),
                firstName: Value(row['first_name'] as String?),
                lastName: Value(row['last_name'] as String?),
                fullName: Value(row['full_name'] as String?),
                avatarUrl: Value(row['avatar_url'] as String?),
                currentCompany: Value(row['current_company'] as String?),
                currentPosition: Value(row['current_position'] as String?),
                location: Value(row['location'] as String?),
                isVerified: Value(row['is_verified'] as bool? ?? false),
                isMentor: Value(row['is_mentor'] as bool? ?? false),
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
}

/// Provides a singleton [ProfileRepository].
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

/// Provides a [ProfileRepository] backed by an in-memory database for testing.
final testProfileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(
    db: ref.read(testDatabaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

/// Current directory filter state.
final directoryFilterProvider =
    StateProvider.autoDispose<DirectoryFilter>((ref) {
  return const DirectoryFilter();
});

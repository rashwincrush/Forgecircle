import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Filter criteria for the groups list.
class GroupFilter {
  const GroupFilter({
    this.searchQuery,
    this.isPrivateOnly = false,
    this.isPublicOnly = false,
  });

  /// Text search across name and description.
  final String? searchQuery;

  /// Show only private groups.
  final bool isPrivateOnly;

  /// Show only public groups.
  final bool isPublicOnly;

  bool get isEmpty =>
      (searchQuery == null || searchQuery!.isEmpty) &&
      !isPrivateOnly &&
      !isPublicOnly;

  GroupFilter copyWith({
    String? searchQuery,
    bool? isPrivateOnly,
    bool? isPublicOnly,
  }) {
    return GroupFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      isPrivateOnly: isPrivateOnly ?? this.isPrivateOnly,
      isPublicOnly: isPublicOnly ?? this.isPublicOnly,
    );
  }
}

/// A page of group results with pagination metadata.
class GroupPage {
  const GroupPage({
    required this.groups,
    required this.hasMore,
    required this.nextOffset,
  });

  final List<Group> groups;
  final bool hasMore;
  final int nextOffset;
}

/// A page of group post results with pagination metadata.
class GroupPostPage {
  const GroupPostPage({
    required this.posts,
    required this.hasMore,
    required this.nextOffset,
  });

  final List<GroupPost> posts;
  final bool hasMore;
  final int nextOffset;
}

/// Repository for browsing groups and their post feeds.
///
/// Reads from the local Drift cache (populated by [syncGroups] and
/// [syncGroupPosts]) and supports search, filter, and pagination.
class GroupRepository {
  GroupRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  static const int pageSize = 20;

  /// Fetches a page of groups from the local cache.
  Future<GroupPage> fetchPage({
    required GroupFilter filter,
    int offset = 0,
    int limit = pageSize,
  }) async {
    final query = db.select(db.groups)
      ..limit(limit, offset: offset)
      ..orderBy([
        (u) => OrderingTerm(expression: u.name),
      ])
      ..where((u) => u.deletedAt.isNull() & u.isApproved.equals(true));

    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final q = '%${filter.searchQuery!}%';
      query.where(
        (u) => u.name.like(q) | u.description.like(q),
      );
    }

    if (filter.isPrivateOnly) {
      query.where((u) => u.isPrivate.equals(true));
    }

    if (filter.isPublicOnly) {
      query.where((u) => u.isPrivate.equals(false));
    }

    final results = await query.get();

    final countQuery = db.selectOnly(db.groups)
      ..addColumns([db.groups.id.count()])
      ..where(
        db.groups.deletedAt.isNull() & db.groups.isApproved.equals(true),
      );

    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final q = '%${filter.searchQuery!}%';
      countQuery.where(
        db.groups.name.like(q) | db.groups.description.like(q),
      );
    }
    if (filter.isPrivateOnly) {
      countQuery.where(db.groups.isPrivate.equals(true));
    }
    if (filter.isPublicOnly) {
      countQuery.where(db.groups.isPrivate.equals(false));
    }

    final countRow = await countQuery.getSingle();
    final totalCount = countRow.read(db.groups.id.count()) ?? 0;
    final hasMore = offset + results.length < totalCount;

    return GroupPage(
      groups: results,
      hasMore: hasMore,
      nextOffset: offset + results.length,
    );
  }

  /// Fetches a single group by ID from the local cache.
  Future<Group?> fetchById(String id) async {
    final query = db.select(db.groups)
      ..where((u) => u.id.equals(id) & u.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  /// Fetches a page of posts for a specific group from the local cache.
  ///
  /// Posts are ordered by createdAt descending (newest first) with
  /// pinned posts appearing at the top.
  Future<GroupPostPage> fetchPosts({
    required String groupId,
    int offset = 0,
    int limit = pageSize,
  }) async {
    final query = db.select(db.groupPosts)
      ..limit(limit, offset: offset)
      ..orderBy([
        (u) => OrderingTerm(
              expression: u.isPinned,
              mode: OrderingMode.desc,
            ),
        (u) => OrderingTerm(
              expression: u.createdAt,
              mode: OrderingMode.desc,
            ),
      ])
      ..where(
        (u) =>
            u.groupId.equals(groupId) &
            u.deletedAt.isNull() &
            u.status.equals('published'),
      );

    final results = await query.get();

    final countQuery = db.selectOnly(db.groupPosts)
      ..addColumns([db.groupPosts.id.count()])
      ..where(
        db.groupPosts.groupId.equals(groupId) &
            db.groupPosts.deletedAt.isNull() &
            db.groupPosts.status.equals('published'),
      );

    final countRow = await countQuery.getSingle();
    final totalCount = countRow.read(db.groupPosts.id.count()) ?? 0;
    final hasMore = offset + results.length < totalCount;

    return GroupPostPage(
      posts: results,
      hasMore: hasMore,
      nextOffset: offset + results.length,
    );
  }

  /// Fetches a single post by ID from the local cache.
  Future<GroupPost?> fetchPostById(String id) async {
    final query = db.select(db.groupPosts)
      ..where((u) => u.id.equals(id) & u.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  /// Syncs groups from Supabase to the local Drift cache.
  Future<int> syncGroups({int limit = 100, int offset = 0}) async {
    try {
      final data = await supabase
          .from('groups')
          .select('id, name, description, created_by, is_private, '
              'group_avatar_url, is_approved, approval_status, tenant_id, '
              'created_at, updated_at')
          .eq('is_approved', true)
          .order('name')
          .range(offset, offset + limit - 1);

      if (data.isEmpty) return 0;

      await db.batch((b) {
        for (final row in data) {
          b.insert(
            db.groups,
            GroupsCompanion.insert(
              id: row['id'] as String,
              name: row['name'] as String,
              description: Value(row['description'] as String?),
              createdBy: Value(row['created_by'] as String?),
              isPrivate: Value(row['is_private'] as bool? ?? false),
              groupAvatarUrl: Value(row['group_avatar_url'] as String?),
              isApproved: Value(row['is_approved'] as bool? ?? true),
              approvalStatus:
                  Value(row['approval_status'] as String? ?? 'approved'),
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
              (old) => GroupsCompanion(
                name: Value(row['name'] as String),
                description: Value(row['description'] as String?),
                isPrivate: Value(row['is_private'] as bool? ?? false),
                groupAvatarUrl: Value(row['group_avatar_url'] as String?),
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

  /// Syncs posts for a specific group from Supabase to the local cache.
  Future<int> syncGroupPosts({
    required String groupId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final data = await supabase
          .from('group_posts')
          .select('id, group_id, author_id, parent_post_id, title, content, '
              'visibility, is_pinned, status, created_at, updated_at, '
              'author:profiles!group_posts_author_id_fkey(full_name, avatar_url)')
          .eq('group_id', groupId)
          .eq('status', 'published')
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      if (data.isEmpty) return 0;

      await db.batch((b) {
        for (final row in data) {
          final author = row['author'] as Map<String, dynamic>?;
          b.insert(
            db.groupPosts,
            GroupPostsCompanion.insert(
              id: row['id'] as String,
              groupId: row['group_id'] as String,
              title: row['title'] as String,
              authorId: Value(row['author_id'] as String?),
              authorName: Value(author?['full_name'] as String?),
              authorAvatarUrl: Value(author?['avatar_url'] as String?),
              parentPostId: Value(row['parent_post_id'] as String?),
              content: Value(row['content'] as String?),
              visibility: Value(row['visibility'] as String? ?? 'tenant'),
              isPinned: Value(row['is_pinned'] as bool? ?? false),
              status: Value(row['status'] as String? ?? 'published'),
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
              (old) => GroupPostsCompanion(
                title: Value(row['title'] as String),
                content: Value(row['content'] as String?),
                isPinned: Value(row['is_pinned'] as bool? ?? false),
                authorName: Value(author?['full_name'] as String?),
                authorAvatarUrl: Value(author?['avatar_url'] as String?),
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

  /// Creates a new group in Supabase.
  /// Returns the created group ID, or null on failure.
  Future<String?> createGroup({
    required String name,
    required String description,
    String? category,
    bool isPrivate = false,
  }) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Not authenticated');
    try {
      final data = await supabase.from('groups').insert({
        'name': name,
        'description': description,
        'category': category,
        'is_private': isPrivate,
        'created_by': userId,
        'is_active': true,
      }).select('id').single();
      return data['id'] as String?;
    } on Exception {
      return null;
    }
  }
}

/// Provides a singleton [GroupRepository].
final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

/// Provides a [GroupRepository] backed by an in-memory database for testing.
final testGroupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository(
    db: ref.read(testDatabaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

/// Current group filter state.
final groupFilterProvider = StateProvider.autoDispose<GroupFilter>((ref) {
  return const GroupFilter();
});

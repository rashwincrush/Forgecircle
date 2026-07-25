import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/groups/group_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late GroupRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = GroupRepository(
      db: db,
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('GroupRepository.fetchPage', () {
    test('returns empty page when no groups', () async {
      final page = await repo.fetchPage(filter: const GroupFilter());

      expect(page.groups, isEmpty);
      expect(page.hasMore, isFalse);
    });

    test('returns groups ordered by name', () async {
      await _insertGroup(db, id: 'g1', name: 'Beta Group');
      await _insertGroup(db, id: 'g2', name: 'Alpha Group');
      await _insertGroup(db, id: 'g3', name: 'Gamma Group');

      final page = await repo.fetchPage(filter: const GroupFilter());

      expect(page.groups.length, 3);
      expect(page.groups[0].name, 'Alpha Group');
      expect(page.groups[1].name, 'Beta Group');
      expect(page.groups[2].name, 'Gamma Group');
    });

    test('paginates correctly', () async {
      for (var i = 0; i < 5; i++) {
        await _insertGroup(db, id: 'g$i', name: 'Group $i');
      }

      final page1 = await repo.fetchPage(
        filter: const GroupFilter(),
        limit: 2,
      );
      expect(page1.groups.length, 2);
      expect(page1.hasMore, isTrue);

      final page2 = await repo.fetchPage(
        filter: const GroupFilter(),
        offset: 4,
        limit: 2,
      );
      expect(page2.groups.length, 1);
      expect(page2.hasMore, isFalse);
    });

    test('filters by search query on name', () async {
      await _insertGroup(db, id: 'g1', name: 'Flutter Enthusiasts');
      await _insertGroup(db, id: 'g2', name: 'Python Developers');

      final page = await repo.fetchPage(
        filter: const GroupFilter(searchQuery: 'flutter'),
      );

      expect(page.groups.length, 1);
      expect(page.groups[0].name, 'Flutter Enthusiasts');
    });

    test('filters by public only', () async {
      await _insertGroup(db, id: 'g1', name: 'Public Group', isPrivate: false);
      await _insertGroup(db, id: 'g2', name: 'Private Group', isPrivate: true);

      final page = await repo.fetchPage(
        filter: const GroupFilter(isPublicOnly: true),
      );

      expect(page.groups.length, 1);
      expect(page.groups[0].name, 'Public Group');
    });

    test('filters by private only', () async {
      await _insertGroup(db, id: 'g1', name: 'Public Group', isPrivate: false);
      await _insertGroup(db, id: 'g2', name: 'Private Group', isPrivate: true);

      final page = await repo.fetchPage(
        filter: const GroupFilter(isPrivateOnly: true),
      );

      expect(page.groups.length, 1);
      expect(page.groups[0].name, 'Private Group');
    });

    test('excludes unapproved groups', () async {
      await _insertGroup(db, id: 'g1', name: 'Approved', isApproved: true);
      await _insertGroup(db, id: 'g2', name: 'Unapproved', isApproved: false);

      final page = await repo.fetchPage(filter: const GroupFilter());

      expect(page.groups.length, 1);
      expect(page.groups[0].name, 'Approved');
    });

    test('excludes soft-deleted groups', () async {
      await _insertGroup(db, id: 'g1', name: 'Active');
      await _insertGroup(
        db,
        id: 'g2',
        name: 'Deleted',
        deletedAt: DateTime.now(),
      );

      final page = await repo.fetchPage(filter: const GroupFilter());

      expect(page.groups.length, 1);
      expect(page.groups[0].name, 'Active');
    });
  });

  group('GroupRepository.fetchById', () {
    test('returns group by id', () async {
      await _insertGroup(
        db,
        id: 'g1',
        name: 'Test Group',
        description: 'A great group',
      );

      final group = await repo.fetchById('g1');

      expect(group, isNotNull);
      expect(group!.name, 'Test Group');
      expect(group.description, 'A great group');
    });

    test('returns null for non-existent id', () async {
      final group = await repo.fetchById('nonexistent');

      expect(group, isNull);
    });

    test('returns null for soft-deleted group', () async {
      await _insertGroup(
        db,
        id: 'g1',
        name: 'Deleted',
        deletedAt: DateTime.now(),
      );

      final group = await repo.fetchById('g1');

      expect(group, isNull);
    });
  });

  group('GroupRepository.fetchPosts', () {
    test('returns empty page when no posts', () async {
      await _insertGroup(db, id: 'g1', name: 'Test Group');

      final page = await repo.fetchPosts(groupId: 'g1');

      expect(page.posts, isEmpty);
      expect(page.hasMore, isFalse);
    });

    test('returns posts ordered by pinned first, then createdAt desc',
        () async {
      await _insertGroup(db, id: 'g1', name: 'Test Group');
      final now = DateTime.now();

      await _insertPost(
        db,
        id: 'p1',
        groupId: 'g1',
        title: 'Regular Post 1',
        isPinned: false,
        createdAt: now.subtract(const Duration(hours: 1)),
      );
      await _insertPost(
        db,
        id: 'p2',
        groupId: 'g1',
        title: 'Pinned Post',
        isPinned: true,
        createdAt: now.subtract(const Duration(hours: 2)),
      );
      await _insertPost(
        db,
        id: 'p3',
        groupId: 'g1',
        title: 'Regular Post 2',
        isPinned: false,
        createdAt: now,
      );

      final page = await repo.fetchPosts(groupId: 'g1');

      expect(page.posts.length, 3);
      expect(page.posts[0].title, 'Pinned Post');
      expect(page.posts[1].title, 'Regular Post 2');
      expect(page.posts[2].title, 'Regular Post 1');
    });

    test('paginates correctly', () async {
      await _insertGroup(db, id: 'g1', name: 'Test Group');
      final now = DateTime.now();

      for (var i = 0; i < 5; i++) {
        await _insertPost(
          db,
          id: 'p$i',
          groupId: 'g1',
          title: 'Post $i',
          createdAt: now.subtract(Duration(hours: i)),
        );
      }

      final page1 = await repo.fetchPosts(
        groupId: 'g1',
        limit: 2,
      );
      expect(page1.posts.length, 2);
      expect(page1.hasMore, isTrue);

      final page2 = await repo.fetchPosts(
        groupId: 'g1',
        offset: 4,
        limit: 2,
      );
      expect(page2.posts.length, 1);
      expect(page2.hasMore, isFalse);
    });

    test('only returns posts for the specified group', () async {
      await _insertGroup(db, id: 'g1', name: 'Group 1');
      await _insertGroup(db, id: 'g2', name: 'Group 2');

      await _insertPost(db, id: 'p1', groupId: 'g1', title: 'Group 1 Post');
      await _insertPost(db, id: 'p2', groupId: 'g2', title: 'Group 2 Post');

      final page = await repo.fetchPosts(groupId: 'g1');

      expect(page.posts.length, 1);
      expect(page.posts[0].title, 'Group 1 Post');
    });

    test('excludes non-published posts', () async {
      await _insertGroup(db, id: 'g1', name: 'Test Group');
      await _insertPost(
        db,
        id: 'p1',
        groupId: 'g1',
        title: 'Published',
        status: 'published',
      );
      await _insertPost(
        db,
        id: 'p2',
        groupId: 'g1',
        title: 'Draft',
        status: 'draft',
      );

      final page = await repo.fetchPosts(groupId: 'g1');

      expect(page.posts.length, 1);
      expect(page.posts[0].title, 'Published');
    });

    test('excludes soft-deleted posts', () async {
      await _insertGroup(db, id: 'g1', name: 'Test Group');
      await _insertPost(db, id: 'p1', groupId: 'g1', title: 'Active');
      await _insertPost(
        db,
        id: 'p2',
        groupId: 'g1',
        title: 'Deleted',
        deletedAt: DateTime.now(),
      );

      final page = await repo.fetchPosts(groupId: 'g1');

      expect(page.posts.length, 1);
      expect(page.posts[0].title, 'Active');
    });
  });

  group('GroupRepository.fetchPostById', () {
    test('returns post by id', () async {
      await _insertGroup(db, id: 'g1', name: 'Test Group');
      await _insertPost(
        db,
        id: 'p1',
        groupId: 'g1',
        title: 'Test Post',
        content: 'Post content',
      );

      final post = await repo.fetchPostById('p1');

      expect(post, isNotNull);
      expect(post!.title, 'Test Post');
      expect(post.content, 'Post content');
    });

    test('returns null for non-existent id', () async {
      final post = await repo.fetchPostById('nonexistent');

      expect(post, isNull);
    });
  });

  group('GroupFilter', () {
    test('isEmpty returns true when no filters active', () {
      const filter = GroupFilter();
      expect(filter.isEmpty, isTrue);
    });

    test('isEmpty returns false when search query is set', () {
      const filter = GroupFilter(searchQuery: 'test');
      expect(filter.isEmpty, isFalse);
    });

    test('isEmpty returns false when isPublicOnly is true', () {
      const filter = GroupFilter(isPublicOnly: true);
      expect(filter.isEmpty, isFalse);
    });

    test('copyWith preserves unchanged values', () {
      const filter = GroupFilter(searchQuery: 'test');
      final updated = filter.copyWith(isPublicOnly: true);

      expect(updated.searchQuery, 'test');
      expect(updated.isPublicOnly, isTrue);
    });
  });
}

Future<void> _insertGroup(
  AppDatabase db, {
  required String id,
  required String name,
  String? description,
  bool? isPrivate,
  bool? isApproved,
  DateTime? deletedAt,
}) async {
  await db.into(db.groups).insert(
        GroupsCompanion.insert(
          id: id,
          name: name,
          description: Value(description),
          isPrivate: Value(isPrivate ?? false),
          isApproved: Value(isApproved ?? true),
          approvalStatus: Value(isApproved == false ? 'pending' : 'approved'),
          deletedAt: Value(deletedAt),
        ),
      );
}

Future<void> _insertPost(
  AppDatabase db, {
  required String id,
  required String groupId,
  required String title,
  String? content,
  String? status,
  bool? isPinned,
  DateTime? createdAt,
  DateTime? deletedAt,
}) async {
  await db.into(db.groupPosts).insert(
        GroupPostsCompanion.insert(
          id: id,
          groupId: groupId,
          title: title,
          content: Value(content),
          status: Value(status ?? 'published'),
          isPinned: Value(isPinned ?? false),
          createdAt: Value(createdAt),
          deletedAt: Value(deletedAt),
        ),
      );
}

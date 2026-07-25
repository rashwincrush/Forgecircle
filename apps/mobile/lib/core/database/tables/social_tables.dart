import 'package:drift/drift.dart';

import '../syncable_table.dart';

/// Local cache of events.
/// Mirrors a subset of `public.events`.
class Events extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();
  TextColumn get venue => text().nullable()();
  BoolColumn get isVirtual => boolean().withDefault(const Constant(false))();
  TextColumn get virtualLink => text().nullable()();
  TextColumn get organizerId => text().nullable()();
  TextColumn get featuredImageUrl => text().nullable()();
  BoolColumn get isFeatured => boolean().withDefault(const Constant(false))();
  TextColumn get category => text().withDefault(const Constant('General'))();
  IntColumn get maxAttendees => integer().nullable()();
  BoolColumn get isPublished => boolean().withDefault(const Constant(false))();
  TextColumn get slug => text().nullable()();
  TextColumn get eventType =>
      text().withDefault(const Constant('networking'))();
  TextColumn get tenantId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of groups.
/// Mirrors a subset of `public.groups`.
class Groups extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get createdBy => text().nullable()();
  BoolColumn get isPrivate => boolean().withDefault(const Constant(false))();
  TextColumn get groupAvatarUrl => text().nullable()();
  BoolColumn get isApproved => boolean().withDefault(const Constant(false))();
  TextColumn get approvalStatus =>
      text().withDefault(const Constant('pending'))();
  TextColumn get tenantId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of group posts (read-only feed).
/// Mirrors a subset of `public.group_posts`.
class GroupPosts extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get groupId => text()();
  TextColumn get authorId => text().nullable()();
  TextColumn get authorName => text().nullable()();
  TextColumn get authorAvatarUrl => text().nullable()();
  TextColumn get parentPostId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get content => text().nullable()();
  TextColumn get visibility => text().withDefault(const Constant('tenant'))();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  TextColumn get status => text().withDefault(const Constant('published'))();
  IntColumn get commentCount => integer().withDefault(const Constant(0))();
  IntColumn get likeCount => integer().withDefault(const Constant(0))();
  TextColumn get tenantId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of the authenticated user's connections.
/// Mirrors a subset of `public.connections`.
class Connections extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get requesterId => text().nullable()();
  TextColumn get addresseeId => text().nullable()();
  TextColumn get status => text()
      .withDefault(const Constant('pending'))(); // pending|accepted|declined
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of direct messages for offline read.
/// Mirrors a subset of `public.dm_messages`.
class DmMessages extends Table with SyncableTable {
  TextColumn get id => text()();
  TextColumn get senderId => text().nullable()();
  TextColumn get recipientId => text().nullable()();
  TextColumn get body => text().nullable()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

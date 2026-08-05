import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Repository for user notifications.
///
/// Reads from the local Drift cache (populated by [syncNotifications])
/// and supports pagination and mark-as-read operations.
class NotificationRepository {
  NotificationRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  static const int pageSize = 50;

  /// Fetches a page of notifications from the local cache, newest first.
  Future<List<Notification>> fetchPage({int offset = 0, int limit = pageSize}) async {
    final query = db.select(db.notifications)
      ..limit(limit, offset: offset)
      ..orderBy([(u) => OrderingTerm(expression: u.createdAt, mode: OrderingMode.desc)]);

    return query.get();
  }

  /// Fetches the count of unread notifications from the local cache.
  Future<int> fetchUnreadCount() async {
    final count = await (db.selectOnly(db.notifications)
          ..addColumns([db.notifications.id.count()])
          ..where(db.notifications.isRead.equals(false)))
        .map((row) => row.read(db.notifications.id.count()) ?? 0)
        .getSingle();
    return count;
  }

  /// Syncs notifications from Supabase into the local Drift cache.
  Future<int> syncNotifications({int limit = 100, int offset = 0}) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return 0;

    try {
      final data = await supabase
          .from('notifications')
          .select('*')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      await db.batch((b) {
        for (final row in data) {
          b.insert(
            db.notifications,
            NotificationsCompanion.insert(
              id: row['id'] as String,
              userId: Value(row['user_id'] as String?),
              type: Value(row['type'] as String?),
              title: Value(row['title'] as String?),
              body: Value(row['body'] as String?),
              linkUrl: Value(row['link_url'] as String?),
              isRead: Value((row['is_read'] as bool?) ?? false),
              createdAt: Value(row['created_at'] != null
                  ? DateTime.parse(row['created_at'] as String)
                  : null),
            ),
            onConflict: DoUpdate(
              (old) => NotificationsCompanion(
                type: Value(row['type'] as String?),
                title: Value(row['title'] as String?),
                body: Value(row['body'] as String?),
                linkUrl: Value(row['link_url'] as String?),
                isRead: Value((row['is_read'] as bool?) ?? false),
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

  /// Marks a notification as read locally and in Supabase.
  Future<void> markAsRead(String notificationId) async {
    await (db.update(db.notifications)..where((u) => u.id.equals(notificationId)))
        .write(NotificationsCompanion(isRead: const Value(true)));

    try {
      await supabase
          .from('notifications')
          .update({'is_read': true}).eq('id', notificationId);
    } on Exception {
      // Local update already succeeded — Supabase sync will retry later.
    }
  }

  /// Marks all notifications as read.
  Future<void> markAllAsRead() async {
    await (db.update(db.notifications)..where((u) => u.isRead.equals(false)))
        .write(NotificationsCompanion(isRead: const Value(true)));

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
    } on Exception {
      // Local update already succeeded.
    }
  }
}

/// Provides a singleton [NotificationRepository].
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

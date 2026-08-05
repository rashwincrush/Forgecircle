import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Repository for direct messages (DMs).
///
/// Uses Supabase RPC `ensure_dm_thread_with` to create/retrieve threads
/// and the `dm_messages` table for message storage.
class MessagingRepository {
  MessagingRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  /// Ensures a DM thread exists with [otherUserId] and returns the thread ID.
  Future<String?> ensureThreadWith(String otherUserId) async {
    try {
      final data = await supabase.rpc('ensure_dm_thread_with', params: {
        'p_other': otherUserId,
      });
      return data as String?;
    } on Exception {
      return null;
    }
  }

  /// Sends a message in a thread via Supabase.
  Future<bool> sendMessage({
    required String threadId,
    required String body,
  }) async {
    try {
      await supabase.from('dm_messages').insert({
        'thread_id': threadId,
        'body': body,
      });
      return true;
    } on Exception {
      return false;
    }
  }

  /// Fetches messages for a thread from Supabase.
  Future<List<Map<String, dynamic>>> fetchMessages({
    required String threadId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final data = await supabase
          .from('dm_messages')
          .select('*')
          .eq('thread_id', threadId)
          .order('created_at', ascending: true)
          .range(offset, offset + limit - 1);
      return (data as List).cast<Map<String, dynamic>>();
    } on Exception {
      return [];
    }
  }

  /// Fetches the current user's DM threads from Supabase.
  Future<List<Map<String, dynamic>>> fetchThreads() async {
    try {
      final data = await supabase
          .from('dm_threads')
          .select('*, dm_messages(*)')
          .order('updated_at', ascending: false);
      return (data as List).cast<Map<String, dynamic>>();
    } on Exception {
      return [];
    }
  }

  /// Syncs recent DM messages into the local Drift cache.
  Future<int> syncMessages({int limit = 100}) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return 0;

    try {
      final data = await supabase
          .from('dm_messages')
          .select('*')
          .or('sender_id.eq.$userId,recipient_id.eq.$userId')
          .order('created_at', ascending: false)
          .limit(limit);

      final list = data as List;
      await db.batch((b) {
        for (final row in list) {
          final m = row as Map<String, dynamic>;
          b.insert(
            db.dmMessages,
            DmMessagesCompanion.insert(
              id: m['id'] as String,
              senderId: Value(m['sender_id'] as String?),
              recipientId: Value(m['recipient_id'] as String?),
              body: Value(m['body'] as String?),
              isRead: Value((m['is_read'] as bool?) ?? false),
              createdAt: Value(m['created_at'] != null
                  ? DateTime.parse(m['created_at'] as String)
                  : null),
            ),
            onConflict: DoUpdate(
              (old) => DmMessagesCompanion(
                body: Value(m['body'] as String?),
                isRead: Value((m['is_read'] as bool?) ?? false),
              ),
            ),
          );
        }
      });

      return list.length;
    } on Exception {
      return 0;
    }
  }
}

/// Provides a singleton [MessagingRepository].
final messagingRepositoryProvider = Provider<MessagingRepository>((ref) {
  return MessagingRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

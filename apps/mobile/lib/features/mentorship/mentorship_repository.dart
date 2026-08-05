import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Repository for mentorship mentors and relationships.
///
/// Reads from the local Drift cache (populated by [syncMentors] and
/// [syncRelationships]) and supports requesting mentorship via
/// Supabase RPC.
class MentorshipRepository {
  MentorshipRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  static const int pageSize = 20;

  /// Fetches a page of active mentors from the local cache.
  Future<List<Mentor>> fetchMentors({int offset = 0, int limit = pageSize}) async {
    final query = db.select(db.mentors)
      ..limit(limit, offset: offset)
      ..orderBy([(u) => OrderingTerm(expression: u.createdAt, mode: OrderingMode.desc)])
      ..where((u) => u.isActive.equals(true));

    return query.get();
  }

  /// Fetches the current user's mentorship relationships from the local cache.
  Future<List<MentorshipRelationship>> fetchRelationships() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return [];

    final query = db.select(db.mentorshipRelationships)
      ..orderBy([(u) => OrderingTerm(expression: u.createdAt, mode: OrderingMode.desc)])
      ..where((u) => u.mentorId.equals(userId) | u.menteeId.equals(userId));

    return query.get();
  }

  /// Syncs mentors from Supabase into the local Drift cache.
  Future<int> syncMentors({int limit = 100, int offset = 0}) async {
    try {
      final data = await supabase
          .rpc('get_mentors_for_current_mentee', params: {
            'p_limit': limit,
            'p_offset': offset,
          });

      final list = data as List;
      await db.batch((b) {
        for (final row in list) {
          final m = row as Map<String, dynamic>;
          b.insert(
            db.mentors,
            MentorsCompanion.insert(
              id: m['id'] as String,
              profileId: Value(m['profile_id'] as String?),
              expertise: Value(m['expertise'] as String?),
              bio: Value(m['bio'] as String?),
              isActive: Value((m['is_active'] as bool?) ?? true),
              tenantId: Value(m['tenant_id'] as String?),
              createdAt: Value(m['created_at'] != null
                  ? DateTime.parse(m['created_at'] as String)
                  : null),
              updatedAt: Value(DateTime.now()),
            ),
            onConflict: DoUpdate(
              (old) => MentorsCompanion(
                profileId: Value(m['profile_id'] as String?),
                expertise: Value(m['expertise'] as String?),
                bio: Value(m['bio'] as String?),
                updatedAt: Value(DateTime.now()),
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

  /// Syncs the current user's mentorship relationships from Supabase.
  Future<int> syncRelationships() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return 0;

    try {
      final data = await supabase
          .from('mentorship_relationships')
          .select('*')
          .or('mentor_id.eq.$userId,mentee_id.eq.$userId')
          .order('created_at', ascending: false);

      final list = data as List;
      await db.batch((b) {
        for (final row in list) {
          final m = row as Map<String, dynamic>;
          b.insert(
            db.mentorshipRelationships,
            MentorshipRelationshipsCompanion.insert(
              id: m['id'] as String,
              mentorId: Value(m['mentor_id'] as String?),
              menteeId: Value(m['mentee_id'] as String?),
              status: Value((m['status'] as String?) ?? 'pending'),
              topics: Value(m['topics'] as String?),
              startDate: Value(m['start_date'] != null
                  ? DateTime.parse(m['start_date'] as String)
                  : null),
              endDate: Value(m['end_date'] != null
                  ? DateTime.parse(m['end_date'] as String)
                  : null),
              createdAt: Value(m['created_at'] != null
                  ? DateTime.parse(m['created_at'] as String)
                  : null),
              updatedAt: Value(DateTime.now()),
            ),
            onConflict: DoUpdate(
              (old) => MentorshipRelationshipsCompanion(
                status: Value((m['status'] as String?) ?? 'pending'),
                topics: Value(m['topics'] as String?),
                updatedAt: Value(DateTime.now()),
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

  /// Requests mentorship from a mentor via Supabase RPC.
  Future<String?> requestMentorship({
    required String mentorId,
    String? message,
    String? topics,
  }) async {
    try {
      final data = await supabase.rpc('request_mentorship', params: {
        'p_mentor_id': mentorId,
        'p_message': message,
        'p_topics': topics,
      });
      return data as String?;
    } on Exception {
      return null;
    }
  }
}

/// Provides a singleton [MentorshipRepository].
final mentorshipRepositoryProvider = Provider<MentorshipRepository>((ref) {
  return MentorshipRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

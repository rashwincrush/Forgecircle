import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Repository for alumni giving contributions.
class ContributionsRepository {
  ContributionsRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  static const int pageSize = 20;

  Future<List<AlumniGivingContribution>> fetchPage({int offset = 0, int limit = pageSize}) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return [];

    final query = db.select(db.alumniGivingContributions)
      ..limit(limit, offset: offset)
      ..orderBy([(u) => OrderingTerm(expression: u.contributedAt, mode: OrderingMode.desc)])
      ..where((u) => u.userId.equals(userId));

    return query.get();
  }

  Future<int> syncContributions({int limit = 100}) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return 0;

    try {
      final data = await supabase
          .from('alumni_giving_contributions')
          .select('*')
          .eq('user_id', userId)
          .order('contributed_at', ascending: false)
          .limit(limit);

      final list = data as List;
      await db.batch((b) {
        for (final row in list) {
          final m = row as Map<String, dynamic>;
          b.insert(
            db.alumniGivingContributions,
            AlumniGivingContributionsCompanion.insert(
              id: m['id'] as String,
              userId: Value(m['user_id'] as String?),
              campaignId: Value(m['campaign_id'] as String?),
              amount: Value(m['amount']?.toString()),
              currency: Value((m['currency'] as String?) ?? 'INR'),
              status: Value((m['status'] as String?) ?? 'pending'),
              paymentMethod: Value(m['payment_method'] as String?),
              contributedAt: Value(m['contributed_at'] != null
                  ? DateTime.parse(m['contributed_at'] as String)
                  : null),
              createdAt: Value(m['created_at'] != null
                  ? DateTime.parse(m['created_at'] as String)
                  : null),
            ),
            onConflict: DoUpdate(
              (old) => AlumniGivingContributionsCompanion(
                amount: Value(m['amount']?.toString()),
                status: Value((m['status'] as String?) ?? 'pending'),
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

final contributionsRepositoryProvider = Provider<ContributionsRepository>((ref) {
  return ContributionsRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

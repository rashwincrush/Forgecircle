import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Repository for placement drives.
class PlacementRepository {
  PlacementRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  static const int pageSize = 20;

  Future<List<PlacementDrive>> fetchPage({int offset = 0, int limit = pageSize}) async {
    final query = db.select(db.placementDrives)
      ..limit(limit, offset: offset)
      ..orderBy([(u) => OrderingTerm(expression: u.driveDate, mode: OrderingMode.desc)])
      ..where((u) => u.deletedAt.isNull());

    return query.get();
  }

  Future<int> syncDrives({int limit = 100, int offset = 0}) async {
    try {
      final data = await supabase
          .from('placement_drives')
          .select('*')
          .order('drive_date', ascending: false)
          .range(offset, offset + limit - 1);

      final list = data as List;
      await db.batch((b) {
        for (final row in list) {
          final m = row as Map<String, dynamic>;
          b.insert(
            db.placementDrives,
            PlacementDrivesCompanion.insert(
              id: m['id'] as String,
              companyId: Value(m['company_id'] as String?),
              title: Value(m['title'] as String?),
              description: Value(m['description'] as String?),
              status: Value((m['status'] as String?) ?? 'scheduled'),
              driveDate: Value(m['drive_date'] != null
                  ? DateTime.parse(m['drive_date'] as String)
                  : null),
              location: Value(m['location'] as String?),
              eligibleCount: Value((m['eligible_count'] as int?) ?? 0),
              placedCount: Value((m['placed_count'] as int?) ?? 0),
              createdAt: Value(m['created_at'] != null
                  ? DateTime.parse(m['created_at'] as String)
                  : null),
            ),
            onConflict: DoUpdate(
              (old) => PlacementDrivesCompanion(
                title: Value(m['title'] as String?),
                status: Value((m['status'] as String?) ?? 'scheduled'),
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

final placementRepositoryProvider = Provider<PlacementRepository>((ref) {
  return PlacementRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

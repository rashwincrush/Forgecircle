import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Repository for companies (CRM).
class CompanyRepository {
  CompanyRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  static const int pageSize = 20;

  Future<List<Company>> fetchPage({int offset = 0, int limit = pageSize}) async {
    final query = db.select(db.companies)
      ..limit(limit, offset: offset)
      ..orderBy([(u) => OrderingTerm(expression: u.name)])
      ..where((u) => u.deletedAt.isNull());

    return query.get();
  }

  Future<Company?> fetchById(String id) async {
    final query = db.select(db.companies)..where((u) => u.id.equals(id));
    return query.getSingleOrNull();
  }

  Future<int> syncCompanies({int limit = 100, int offset = 0}) async {
    try {
      final data = await supabase
          .from('companies')
          .select('id, name, industry, location, website, linkedin_url, logo_url, verification_status, relationship_status, created_by, is_public, is_deleted, created_at')
          .order('name', ascending: true)
          .range(offset, offset + limit - 1);

      final list = data as List;
      await db.batch((b) {
        for (final row in list) {
          final m = row as Map<String, dynamic>;
          b.insert(
            db.companies,
            CompaniesCompanion.insert(
              id: m['id'] as String,
              name: Value(m['name'] as String?),
              industry: Value(m['industry'] as String?),
              location: Value(m['location'] as String?),
              website: Value(m['website'] as String?),
              linkedinUrl: Value(m['linkedin_url'] as String?),
              logoUrl: Value(m['logo_url'] as String?),
              verificationStatus: Value(m['verification_status'] as String?),
              relationshipStatus: Value(m['relationship_status'] as String?),
              createdBy: Value(m['created_by'] as String?),
              isPublic: Value((m['is_public'] as bool?) ?? true),
              createdAt: Value(m['created_at'] != null
                  ? DateTime.parse(m['created_at'] as String)
                  : null),
            ),
            onConflict: DoUpdate(
              (old) => CompaniesCompanion(
                name: Value(m['name'] as String?),
                industry: Value(m['industry'] as String?),
                location: Value(m['location'] as String?),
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

final companyRepositoryProvider = Provider<CompanyRepository>((ref) {
  return CompanyRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

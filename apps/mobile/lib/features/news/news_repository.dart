import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/network/supabase_provider.dart';

/// Repository for news articles.
///
/// Fetches published news directly from Supabase (no local Drift cache
/// for Phase 1 — news is read-only and changes frequently).
class NewsRepository {
  NewsRepository({required this.supabase});

  final SupabaseClient supabase;

  static const int pageSize = 20;

  /// Fetches a page of published news articles from Supabase.
  Future<NewsPage> fetchPage({int offset = 0, int limit = pageSize, String? search}) async {
    try {
      var query = supabase
          .from('news')
          .select('id, title, excerpt, featured_image_url, category_id, created_at, published_at, author_id, slug')
          .eq('status', 'published')
          .order('featured', ascending: false)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      final data = await query;
      final list = data as List;
      return NewsPage(
        items: list.cast<Map<String, dynamic>>(),
        hasMore: list.length >= limit,
        nextOffset: offset + list.length,
      );
    } on Exception {
      return NewsPage(items: [], hasMore: false, nextOffset: offset);
    }
  }

  /// Fetches a single news article by slug.
  Future<Map<String, dynamic>?> fetchBySlug(String slug) async {
    try {
      final data = await supabase
          .from('news')
          .select('*')
          .eq('slug', slug)
          .eq('status', 'published')
          .maybeSingle();
      return data;
    } on Exception {
      return null;
    }
  }

  /// Fetches a single news article by ID.
  Future<Map<String, dynamic>?> fetchById(String id) async {
    try {
      final data = await supabase
          .from('news')
          .select('*')
          .eq('id', id)
          .maybeSingle();
      return data;
    } on Exception {
      return null;
    }
  }
}

/// A page of news results.
class NewsPage {
  NewsPage({required this.items, required this.hasMore, required this.nextOffset});
  final List<Map<String, dynamic>> items;
  final bool hasMore;
  final int nextOffset;
}

/// Provides a singleton [NewsRepository].
final newsRepositoryProvider = Provider<NewsRepository>((ref) {
  return NewsRepository(supabase: ref.read(supabaseClientProvider));
});

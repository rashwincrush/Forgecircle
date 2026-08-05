import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'news_repository.dart';

/// Screen showing the list of published news articles.
class NewsListScreen extends ConsumerStatefulWidget {
  const NewsListScreen({super.key});

  @override
  ConsumerState<NewsListScreen> createState() => _NewsListScreenState();
}

class _NewsListScreenState extends ConsumerState<NewsListScreen> {
  List<Map<String, dynamic>> _articles = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _nextOffset = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoading &&
        _hasMore) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    setState(() => _isLoading = true);
    final repo = ref.read(newsRepositoryProvider);
    final page = await repo.fetchPage(offset: 0);
    setState(() {
      _articles = page.items;
      _hasMore = page.hasMore;
      _nextOffset = page.nextOffset;
      _isLoading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    final repo = ref.read(newsRepositoryProvider);
    final page = await repo.fetchPage(offset: _nextOffset);
    setState(() {
      _articles.addAll(page.items);
      _hasMore = page.hasMore;
      _nextOffset = page.nextOffset;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('News')),
      body: RefreshIndicator(
        onRefresh: _loadInitial,
        child: _articles.isEmpty && !_isLoading
            ? _buildEmptyState()
            : ListView.builder(
                controller: _scrollController,
                itemCount: _articles.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _articles.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final article = _articles[index];
                  return _NewsTile(
                    article: article,
                    onTap: () => _openArticle(article),
                  );
                },
              ),
      ),
    );
  }

  void _openArticle(Map<String, dynamic> article) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _NewsDetailScreen(article: article),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.article_outlined, size: 64, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 16),
          Text('No news articles yet',
              style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _NewsTile extends StatelessWidget {
  const _NewsTile({required this.article, required this.onTap});
  final Map<String, dynamic> article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        title: Text(
          article['title'] as String? ?? 'Untitled',
          style: AppTypography.body.copyWith(fontWeight: FontWeight.bold),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (article['excerpt'] != null)
              Text(
                article['excerpt'] as String,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            if (article['published_at'] != null)
              Text(
                _formatDate(article['published_at'] as String),
                style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant),
              ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}

/// Simple news detail screen.
class _NewsDetailScreen extends StatelessWidget {
  const _NewsDetailScreen({required this.article});
  final Map<String, dynamic> article;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Article')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              article['title'] as String? ?? 'Untitled',
              style: AppTypography.headline,
            ),
            const SizedBox(height: 8),
            if (article['published_at'] != null)
              Text(
                'Published ${article['published_at']}',
                style: AppTypography.caption.copyWith(color: AppColors.onSurfaceVariant),
              ),
            const SizedBox(height: 16),
            if (article['excerpt'] != null) ...[
              Text(article['excerpt'] as String, style: AppTypography.body),
              const SizedBox(height: 16),
            ],
            if (article['content'] != null)
              Text(article['content'] as String, style: AppTypography.body),
          ],
        ),
      ),
    );
  }
}

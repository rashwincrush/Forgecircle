import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'job_repository.dart';

/// Jobs list screen with search and filter capabilities.
///
/// Shows a searchable, filterable list of job postings from the local
/// Drift cache. Pull-to-refresh triggers a Supabase sync. Tapping a
/// job navigates to the job detail screen. Jobs can be bookmarked
/// (saved locally) via the bookmark icon on each tile.
class JobsListScreen extends ConsumerStatefulWidget {
  const JobsListScreen({super.key});

  @override
  ConsumerState<JobsListScreen> createState() => _JobsListScreenState();
}

class _JobsListScreenState extends ConsumerState<JobsListScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  String? _selectedJobType;
  String? _selectedIndustry;
  String? _selectedExperienceLevel;
  bool _isBookmarkedOnly = false;
  bool _showFilters = false;

  List<Job> _jobs = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _nextOffset = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore &&
        !_isLoading) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repo = ref.read(jobRepositoryProvider);
      final filter = _currentFilter();
      final page = await repo.fetchPage(filter: filter);

      setState(() {
        _jobs = page.jobs;
        _hasMore = page.hasMore;
        _nextOffset = page.nextOffset;
        _isLoading = false;
      });
    } on Exception catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);

    try {
      final repo = ref.read(jobRepositoryProvider);
      final filter = _currentFilter();
      final page = await repo.fetchPage(filter: filter, offset: _nextOffset);

      setState(() {
        _jobs.addAll(page.jobs);
        _hasMore = page.hasMore;
        _nextOffset = page.nextOffset;
        _isLoadingMore = false;
      });
    } on Exception {
      setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _onRefresh() async {
    final repo = ref.read(jobRepositoryProvider);
    await repo.syncJobs();
    await _loadInitial();
  }

  JobFilter _currentFilter() {
    return JobFilter(
      searchQuery:
          _searchController.text.isEmpty ? null : _searchController.text,
      jobType: _selectedJobType,
      industry: _selectedIndustry,
      experienceLevel: _selectedExperienceLevel,
      isBookmarkedOnly: _isBookmarkedOnly,
    );
  }

  void _onSearchChanged() => _loadInitial();

  void _toggleFilters() => setState(() => _showFilters = !_showFilters);

  void _onJobTypeChanged(String? value) {
    setState(() => _selectedJobType = value);
    _loadInitial();
  }

  void _onExperienceLevelChanged(String? value) {
    setState(() => _selectedExperienceLevel = value);
    _loadInitial();
  }

  void _onBookmarkedOnlyChanged(bool value) {
    setState(() => _isBookmarkedOnly = value);
    _loadInitial();
  }

  void _clearFilters() {
    setState(() {
      _selectedJobType = null;
      _selectedIndustry = null;
      _selectedExperienceLevel = null;
      _isBookmarkedOnly = false;
    });
    _loadInitial();
  }

  Future<void> _toggleBookmark(Job job) async {
    final repo = ref.read(jobRepositoryProvider);
    await repo.toggleBookmark(job.id);
    await _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jobs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter',
            onPressed: _toggleFilters,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(_showFilters ? 260 : 60),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => _onSearchChanged(),
                  decoration: InputDecoration(
                    hintText: 'Search jobs, companies, locations...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged();
                            },
                          )
                        : null,
                    border: const OutlineInputBorder(
                      borderRadius: AppRadius.mdAll,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                ),
              ),
              if (_showFilters) _buildFilterPanel(theme),
            ],
          ),
        ),
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildFilterPanel(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedJobType,
                  decoration: const InputDecoration(
                    labelText: 'Job Type',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(child: Text('All types')),
                    DropdownMenuItem(
                      value: 'full_time',
                      child: Text('Full-time'),
                    ),
                    DropdownMenuItem(
                      value: 'part_time',
                      child: Text('Part-time'),
                    ),
                    DropdownMenuItem(
                      value: 'contract',
                      child: Text('Contract'),
                    ),
                    DropdownMenuItem(
                      value: 'internship',
                      child: Text('Internship'),
                    ),
                  ],
                  onChanged: _onJobTypeChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                icon: const Icon(Icons.clear_all),
                tooltip: 'Clear filters',
                onPressed: _clearFilters,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedExperienceLevel,
                  decoration: const InputDecoration(
                    labelText: 'Experience',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(child: Text('All levels')),
                    DropdownMenuItem(value: 'entry', child: Text('Entry')),
                    DropdownMenuItem(value: 'mid', child: Text('Mid')),
                    DropdownMenuItem(value: 'senior', child: Text('Senior')),
                    DropdownMenuItem(value: 'lead', child: Text('Lead')),
                  ],
                  onChanged: _onExperienceLevelChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FilterChip(
            label: const Text('Bookmarked only'),
            selected: _isBookmarkedOnly,
            onSelected: _onBookmarkedOnlyChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: AppSpacing.md),
            Text('Failed to load jobs', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: _loadInitial, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_jobs.isEmpty) {
      return _buildEmptyState(theme);
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _jobs.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _jobs.length) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          final job = _jobs[index];
          return _JobListTile(
            job: job,
            onTap: () => context.go('/jobs/${job.id}'),
            onBookmark: () => _toggleBookmark(job),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    final hasFilters = _selectedJobType != null ||
        _selectedIndustry != null ||
        _selectedExperienceLevel != null ||
        _isBookmarkedOnly ||
        _searchController.text.isNotEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasFilters ? Icons.search_off : Icons.work_off,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            hasFilters ? 'No jobs found' : 'No jobs yet',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            hasFilters
                ? 'Try adjusting your search or filters'
                : 'Pull down to refresh and sync from server',
            style: AppTypography.caption
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          if (hasFilters) ...[
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Clear filters'),
            ),
          ],
        ],
      ),
    );
  }
}

/// A list tile showing a job's title, company, location, and type.
class _JobListTile extends StatelessWidget {
  const _JobListTile({
    required this.job,
    required this.onTap,
    required this.onBookmark,
  });

  final Job job;
  final VoidCallback onTap;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(
          backgroundColor: AppColors.roleEmployer,
          child: Icon(Icons.work, color: AppColors.onPrimary),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                job.title,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (job.companyName != null)
              Text(
                job.companyName!,
                style: AppTypography.caption
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    job.location,
                    style: AppTypography.caption
                        .copyWith(color: theme.colorScheme.onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (job.jobType != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _JobTypeBadge(type: job.jobType!),
                ],
              ],
            ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(
            job.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            color: job.isBookmarked ? AppColors.roleStudent : null,
          ),
          onPressed: onBookmark,
          tooltip: 'Bookmark',
        ),
      ),
    );
  }
}

/// A small badge showing the job type.
class _JobTypeBadge extends StatelessWidget {
  const _JobTypeBadge({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final label = _formatLabel(type);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.roleEmployer.withValues(alpha: 0.1),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: AppColors.roleEmployer,
          fontSize: 10,
        ),
      ),
    );
  }

  String _formatLabel(String type) {
    return type
        .split('_')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}

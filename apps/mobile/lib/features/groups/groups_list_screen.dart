import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'group_repository.dart';

/// Groups list screen with search and filter.
///
/// Shows a searchable, filterable list of groups from the local Drift
/// cache. Pull-to-refresh triggers a Supabase sync. Tapping a group
/// navigates to the group detail screen with its post feed.
class GroupsListScreen extends ConsumerStatefulWidget {
  const GroupsListScreen({super.key});

  @override
  ConsumerState<GroupsListScreen> createState() => _GroupsListScreenState();
}

class _GroupsListScreenState extends ConsumerState<GroupsListScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  bool _isPublicOnly = false;
  bool _isPrivateOnly = false;
  bool _showFilters = false;

  List<Group> _groups = [];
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
      final repo = ref.read(groupRepositoryProvider);
      final filter = _currentFilter();
      final page = await repo.fetchPage(filter: filter);

      setState(() {
        _groups = page.groups;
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
      final repo = ref.read(groupRepositoryProvider);
      final filter = _currentFilter();
      final page = await repo.fetchPage(filter: filter, offset: _nextOffset);

      setState(() {
        _groups.addAll(page.groups);
        _hasMore = page.hasMore;
        _nextOffset = page.nextOffset;
        _isLoadingMore = false;
      });
    } on Exception {
      setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _onRefresh() async {
    final repo = ref.read(groupRepositoryProvider);
    await repo.syncGroups();
    await _loadInitial();
  }

  GroupFilter _currentFilter() {
    return GroupFilter(
      searchQuery:
          _searchController.text.isEmpty ? null : _searchController.text,
      isPublicOnly: _isPublicOnly,
      isPrivateOnly: _isPrivateOnly,
    );
  }

  void _onSearchChanged() => _loadInitial();

  void _toggleFilters() => setState(() => _showFilters = !_showFilters);

  void _onPublicOnlyChanged(bool value) {
    setState(() {
      _isPublicOnly = value;
      if (value) _isPrivateOnly = false;
    });
    _loadInitial();
  }

  void _onPrivateOnlyChanged(bool value) {
    setState(() {
      _isPrivateOnly = value;
      if (value) _isPublicOnly = false;
    });
    _loadInitial();
  }

  void _clearFilters() {
    setState(() {
      _isPublicOnly = false;
      _isPrivateOnly = false;
    });
    _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Groups'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter',
            onPressed: _toggleFilters,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(_showFilters ? 120 : 60),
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
                    hintText: 'Search groups...',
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
              if (_showFilters) _buildFilterPanel(),
            ],
          ),
        ),
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildFilterPanel() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          FilterChip(
            label: const Text('Public'),
            selected: _isPublicOnly,
            onSelected: _onPublicOnlyChanged,
          ),
          const SizedBox(width: AppSpacing.sm),
          FilterChip(
            label: const Text('Private'),
            selected: _isPrivateOnly,
            onSelected: _onPrivateOnlyChanged,
          ),
          const Spacer(),
          if (_isPublicOnly || _isPrivateOnly)
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Clear'),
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
            Text('Failed to load groups', style: theme.textTheme.titleMedium),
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

    if (_groups.isEmpty) {
      return _buildEmptyState(theme);
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _groups.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _groups.length) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          final group = _groups[index];
          return _GroupListTile(
            group: group,
            onTap: () => context.go('/groups/${group.id}'),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    final hasFilters =
        _isPublicOnly || _isPrivateOnly || _searchController.text.isNotEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasFilters ? Icons.search_off : Icons.group_off,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            hasFilters ? 'No groups found' : 'No groups yet',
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

/// A list tile showing a group's avatar, name, and description.
class _GroupListTile extends StatelessWidget {
  const _GroupListTile({required this.group, required this.onTap});

  final Group group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.roleAlumni,
          backgroundImage: group.groupAvatarUrl != null
              ? NetworkImage(group.groupAvatarUrl!)
              : null,
          child: group.groupAvatarUrl == null
              ? const Icon(Icons.group, color: AppColors.onPrimary)
              : null,
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                group.name,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (group.isPrivate) ...[
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.lock, size: 14, color: AppColors.roleStudent),
            ],
          ],
        ),
        subtitle: group.description != null && group.description!.isNotEmpty
            ? Text(
                group.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              )
            : null,
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

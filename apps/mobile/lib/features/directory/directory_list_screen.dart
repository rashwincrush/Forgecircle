import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'profile_repository.dart';

/// Directory list screen with search and filter capabilities.
///
/// Shows a searchable, filterable list of alumni/student profiles from
/// the local Drift cache. Pull-to-refresh triggers a Supabase sync.
/// Tapping a profile navigates to the profile detail screen.
class DirectoryListScreen extends ConsumerStatefulWidget {
  const DirectoryListScreen({super.key});

  @override
  ConsumerState<DirectoryListScreen> createState() =>
      _DirectoryListScreenState();
}

class _DirectoryListScreenState extends ConsumerState<DirectoryListScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  String? _selectedRole;
  bool _isMentorOnly = false;
  bool _isVerifiedOnly = false;
  bool _showFilters = false;

  List<Profile> _profiles = [];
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
      final repo = ref.read(profileRepositoryProvider);
      final filter = _currentFilter();
      final page = await repo.fetchPage(filter: filter);

      setState(() {
        _profiles = page.profiles;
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
      final repo = ref.read(profileRepositoryProvider);
      final filter = _currentFilter();
      final page = await repo.fetchPage(filter: filter, offset: _nextOffset);

      setState(() {
        _profiles.addAll(page.profiles);
        _hasMore = page.hasMore;
        _nextOffset = page.nextOffset;
        _isLoadingMore = false;
      });
    } on Exception {
      setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _onRefresh() async {
    final repo = ref.read(profileRepositoryProvider);
    await repo.syncProfiles();
    await _loadInitial();
  }

  DirectoryFilter _currentFilter() {
    return DirectoryFilter(
      searchQuery:
          _searchController.text.isEmpty ? null : _searchController.text,
      role: _selectedRole,
      isMentorOnly: _isMentorOnly,
      isVerifiedOnly: _isVerifiedOnly,
    );
  }

  void _onSearchChanged() {
    _loadInitial();
  }

  void _toggleFilters() {
    setState(() => _showFilters = !_showFilters);
  }

  void _onRoleChanged(String? role) {
    setState(() => _selectedRole = role);
    _loadInitial();
  }

  void _onMentorOnlyChanged(bool value) {
    setState(() => _isMentorOnly = value);
    _loadInitial();
  }

  void _onVerifiedOnlyChanged(bool value) {
    setState(() => _isVerifiedOnly = value);
    _loadInitial();
  }

  void _clearFilters() {
    setState(() {
      _selectedRole = null;
      _isMentorOnly = false;
      _isVerifiedOnly = false;
    });
    _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Directory'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter',
            onPressed: _toggleFilters,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(_showFilters ? 180 : 60),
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
                    hintText: 'Search by name, company, role...',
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
                  value: _selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(child: Text('All roles')),
                    DropdownMenuItem(
                      value: 'alumni',
                      child: Text('Alumni'),
                    ),
                    DropdownMenuItem(
                      value: 'student',
                      child: Text('Student'),
                    ),
                    DropdownMenuItem(
                      value: 'employer',
                      child: Text('Employer'),
                    ),
                    DropdownMenuItem(
                      value: 'placement_officer',
                      child: Text('Placement Officer'),
                    ),
                  ],
                  onChanged: _onRoleChanged,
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
              FilterChip(
                label: const Text('Mentors only'),
                selected: _isMentorOnly,
                onSelected: _onMentorOnlyChanged,
              ),
              const SizedBox(width: AppSpacing.sm),
              FilterChip(
                label: const Text('Verified only'),
                selected: _isVerifiedOnly,
                onSelected: _onVerifiedOnlyChanged,
              ),
            ],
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
            Text(
              'Failed to load directory',
              style: theme.textTheme.titleMedium,
            ),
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

    if (_profiles.isEmpty) {
      return _buildEmptyState(theme);
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _profiles.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _profiles.length) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          return _ProfileListTile(
            profile: _profiles[index],
            onTap: () => context.go('/directory/${_profiles[index].id}'),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    final hasFilters = _selectedRole != null ||
        _isMentorOnly ||
        _isVerifiedOnly ||
        _searchController.text.isNotEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasFilters ? Icons.search_off : Icons.people_outline,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            hasFilters ? 'No matches found' : 'No profiles yet',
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

/// A list tile showing a profile's avatar, name, and subtitle.
class _ProfileListTile extends StatelessWidget {
  const _ProfileListTile({required this.profile, required this.onTap});

  final Profile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = profile.fullName ??
        [profile.firstName, profile.lastName].where((s) => s != null).join(' ');
    final displayName = name.isNotEmpty ? name : profile.email;

    final subtitle = [
      profile.currentPosition,
      profile.currentCompany,
    ].where((s) => s != null && s.isNotEmpty).join(' at ');

    final locationText = profile.location;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppColors.roleAlumni,
          backgroundImage: profile.avatarUrl != null
              ? NetworkImage(profile.avatarUrl!)
              : null,
          child: profile.avatarUrl == null
              ? Text(
                  _initials(displayName),
                  style:
                      AppTypography.title.copyWith(color: AppColors.onPrimary),
                )
              : null,
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                displayName,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            if (profile.isVerified) ...[
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.verified,
                size: 16,
                color: AppColors.roleStudent,
              ),
            ],
            if (profile.isMentor) ...[
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.school, size: 16, color: AppColors.roleAlumni),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (subtitle.isNotEmpty)
              Text(
                subtitle,
                style: AppTypography.caption
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (locationText != null && locationText.isNotEmpty)
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    locationText,
                    style: AppTypography.caption
                        .copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.split(' ').where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

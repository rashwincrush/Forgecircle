import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import 'event_repository.dart';

/// Events list screen with search, date filter, and category filter.
///
/// Shows a searchable, filterable list of events from the local Drift
/// cache. Pull-to-refresh triggers a Supabase sync. Tapping an event
/// navigates to the event detail screen. Includes a toggle between
/// list view and calendar view (CIRCLE-422).
class EventsListScreen extends ConsumerStatefulWidget {
  const EventsListScreen({super.key});

  @override
  ConsumerState<EventsListScreen> createState() => _EventsListScreenState();
}

class _EventsListScreenState extends ConsumerState<EventsListScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  String? _selectedCategory;
  String? _selectedEventType;
  EventDateRange? _selectedDateRange;
  bool _showFilters = false;
  bool _isFeaturedOnly = false;

  List<Event> _events = [];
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
      final repo = ref.read(eventRepositoryProvider);
      final filter = _currentFilter();
      final page = await repo.fetchPage(filter: filter);

      setState(() {
        _events = page.events;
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
      final repo = ref.read(eventRepositoryProvider);
      final filter = _currentFilter();
      final page = await repo.fetchPage(filter: filter, offset: _nextOffset);

      setState(() {
        _events.addAll(page.events);
        _hasMore = page.hasMore;
        _nextOffset = page.nextOffset;
        _isLoadingMore = false;
      });
    } on Exception {
      setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _onRefresh() async {
    final repo = ref.read(eventRepositoryProvider);
    await repo.syncEvents();
    await _loadInitial();
  }

  EventFilter _currentFilter() {
    return EventFilter(
      searchQuery:
          _searchController.text.isEmpty ? null : _searchController.text,
      category: _selectedCategory,
      eventType: _selectedEventType,
      dateRange: _selectedDateRange,
      isFeaturedOnly: _isFeaturedOnly,
    );
  }

  void _onSearchChanged() => _loadInitial();

  void _toggleFilters() => setState(() => _showFilters = !_showFilters);

  void _onCategoryChanged(String? value) {
    setState(() => _selectedCategory = value);
    _loadInitial();
  }

  void _onEventTypeChanged(String? value) {
    setState(() => _selectedEventType = value);
    _loadInitial();
  }

  void _onFeaturedOnlyChanged(bool value) {
    setState(() => _isFeaturedOnly = value);
    _loadInitial();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _selectedDateRange != null
          ? DateTimeRange(
              start: _selectedDateRange!.start,
              end: _selectedDateRange!.end,
            )
          : null,
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = EventDateRange(
          start: picked.start,
          end: picked.end.add(const Duration(days: 1)),
        );
      });
      await _loadInitial();
    }
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = null;
      _selectedEventType = null;
      _selectedDateRange = null;
      _isFeaturedOnly = false;
    });
    _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Events'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter',
            onPressed: _toggleFilters,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(_showFilters ? 220 : 60),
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
                    hintText: 'Search events, venues...',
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
                  value: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      child: Text('All categories'),
                    ),
                    DropdownMenuItem(value: 'General', child: Text('General')),
                    DropdownMenuItem(value: 'Career', child: Text('Career')),
                    DropdownMenuItem(value: 'Social', child: Text('Social')),
                    DropdownMenuItem(value: 'Tech', child: Text('Tech')),
                  ],
                  onChanged: _onCategoryChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedEventType,
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(child: Text('All types')),
                    DropdownMenuItem(
                      value: 'networking',
                      child: Text('Networking'),
                    ),
                    DropdownMenuItem(
                      value: 'workshop',
                      child: Text('Workshop'),
                    ),
                    DropdownMenuItem(value: 'webinar', child: Text('Webinar')),
                    DropdownMenuItem(
                      value: 'conference',
                      child: Text('Conference'),
                    ),
                  ],
                  onChanged: _onEventTypeChanged,
                ),
              ),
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
              OutlinedButton.icon(
                onPressed: _pickDateRange,
                icon: const Icon(Icons.date_range, size: 18),
                label: Text(
                  _selectedDateRange != null
                      ? '${_formatDate(_selectedDateRange!.start)} - '
                          '${_formatDate(_selectedDateRange!.end)}'
                      : 'Date range',
                ),
              ),
              if (_selectedDateRange != null) ...[
                const SizedBox(width: AppSpacing.sm),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    setState(() => _selectedDateRange = null);
                    _loadInitial();
                  },
                ),
              ],
              const Spacer(),
              FilterChip(
                label: const Text('Featured'),
                selected: _isFeaturedOnly,
                onSelected: _onFeaturedOnlyChanged,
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
      return ErrorState(
        title: 'Failed to load events',
        message: _error!,
        onRetry: _loadInitial,
      );
    }

    if (_events.isEmpty) {
      return _buildEmptyState(theme);
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _events.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _events.length) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          final event = _events[index];
          return _EventListTile(
            event: event,
            onTap: () => context.go('/events/${event.id}'),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    final hasFilters = _selectedCategory != null ||
        _selectedEventType != null ||
        _selectedDateRange != null ||
        _isFeaturedOnly ||
        _searchController.text.isNotEmpty;

    if (hasFilters) {
      return EmptyState(
        icon: Icons.search_off,
        title: 'No events found',
        subtitle: 'Try adjusting your search or filters',
        actionLabel: 'Clear filters',
        onAction: _clearFilters,
      );
    }

    return const EmptyState(
      icon: Icons.event_busy,
      title: 'No Events',
      subtitle: 'There are no upcoming events. Check back soon!',
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

/// A list tile showing an event's date, title, venue, and type.
class _EventListTile extends StatelessWidget {
  const _EventListTile({required this.event, required this.onTap});

  final Event event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        onTap: onTap,
        leading: _EventDateBadge(startDate: event.startDate),
        title: Row(
          children: [
            Flexible(
              child: Text(
                event.title,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (event.isFeatured) ...[
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.star, size: 16, color: AppColors.roleStudent),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (event.venue != null)
              Row(
                children: [
                  Icon(
                    event.isVirtual
                        ? Icons.videocam_outlined
                        : Icons.location_on_outlined,
                    size: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      event.venue!,
                      style: AppTypography.caption
                          .copyWith(color: theme.colorScheme.onSurfaceVariant),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            Row(
              children: [
                Icon(
                  Icons.schedule,
                  size: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 2),
                Text(
                  _formatTime(event.startDate),
                  style: AppTypography.caption
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(width: AppSpacing.sm),
                _EventTypeBadge(type: event.eventType),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }
}

/// A badge showing the event date in a calendar-style format.
class _EventDateBadge extends StatelessWidget {
  const _EventDateBadge({required this.startDate});

  final DateTime startDate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.roleStudent.withValues(alpha: 0.1),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.roleStudent.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _monthAbbrev(startDate.month),
            style: AppTypography.caption.copyWith(
              color: AppColors.roleStudent,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${startDate.day}',
            style: AppTypography.title.copyWith(
              color: AppColors.roleStudent,
            ),
          ),
        ],
      ),
    );
  }

  String _monthAbbrev(int month) {
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return months[month - 1];
  }
}

/// A small badge showing the event type.
class _EventTypeBadge extends StatelessWidget {
  const _EventTypeBadge({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.roleAlumni.withValues(alpha: 0.1),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        _formatLabel(type),
        style: AppTypography.caption.copyWith(
          color: AppColors.roleAlumni,
          fontSize: 10,
        ),
      ),
    );
  }

  String _formatLabel(String type) {
    return type[0].toUpperCase() + type.substring(1);
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'event_repository.dart';

/// Calendar view for events with month/week toggle.
///
/// Shows a calendar grid with dots on days that have events. Tapping
/// a day shows the events for that day in a bottom sheet. Tapping an
/// event navigates to the event detail screen.
class EventsCalendarScreen extends ConsumerStatefulWidget {
  const EventsCalendarScreen({super.key});

  @override
  ConsumerState<EventsCalendarScreen> createState() =>
      _EventsCalendarScreenState();
}

class _EventsCalendarScreenState extends ConsumerState<EventsCalendarScreen> {
  DateTime _focusedDate = DateTime.now();
  DateTime? _selectedDate;
  CalendarViewMode _viewMode = CalendarViewMode.month;
  Map<DateTime, List<Event>> _eventsByDate = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);

    try {
      final repo = ref.read(eventRepositoryProvider);
      final events =
          await repo.fetchByMonth(_focusedDate.year, _focusedDate.month);

      final map = <DateTime, List<Event>>{};
      for (final event in events) {
        final dayKey = DateTime(
          event.startDate.year,
          event.startDate.month,
          event.startDate.day,
        );
        map.putIfAbsent(dayKey, () => []).add(event);
      }

      setState(() {
        _eventsByDate = map;
        _isLoading = false;
      });
    } on Exception {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _onRefresh() async {
    final repo = ref.read(eventRepositoryProvider);
    await repo.syncEvents();
    await _loadEvents();
  }

  void _previousPeriod() {
    setState(() {
      if (_viewMode == CalendarViewMode.month) {
        _focusedDate = DateTime(_focusedDate.year, _focusedDate.month - 1);
      } else {
        _focusedDate = _focusedDate.subtract(const Duration(days: 7));
      }
    });
    _loadEvents();
  }

  void _nextPeriod() {
    setState(() {
      if (_viewMode == CalendarViewMode.month) {
        _focusedDate = DateTime(_focusedDate.year, _focusedDate.month + 1);
      } else {
        _focusedDate = _focusedDate.add(const Duration(days: 7));
      }
    });
    _loadEvents();
  }

  void _onViewModeChanged(CalendarViewMode mode) {
    setState(() => _viewMode = mode);
    _loadEvents();
  }

  void _onDaySelected(DateTime day) {
    setState(() => _selectedDate = day);
    _showEventsForDay(day);
  }

  void _showEventsForDay(DateTime day) {
    final dayKey = DateTime(day.year, day.month, day.day);
    final events = _eventsByDate[dayKey] ?? [];

    showModalBottomSheet<void>(
      context: context,
      builder: (context) => _DayEventsSheet(
        date: day,
        events: events,
        onEventTap: (event) {
          Navigator.pop(context);
          context.go('/events/${event.id}');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_periodLabel()),
        actions: [
          _ViewModeToggle(
            mode: _viewMode,
            onChanged: _onViewModeChanged,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _previousPeriod,
              ),
              Text(
                _viewMode == CalendarViewMode.month
                    ? _monthYearLabel(_focusedDate)
                    : _weekLabel(_focusedDate),
                style: theme.textTheme.titleSmall,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: _nextPeriod,
              ),
            ],
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _viewMode == CalendarViewMode.month
                ? _MonthCalendar(
                    focusedDate: _focusedDate,
                    eventsByDate: _eventsByDate,
                    selectedDate: _selectedDate,
                    onDaySelected: _onDaySelected,
                  )
                : _WeekCalendar(
                    focusedDate: _focusedDate,
                    eventsByDate: _eventsByDate,
                    selectedDate: _selectedDate,
                    onDaySelected: _onDaySelected,
                  ),
      ),
    );
  }

  String _periodLabel() => 'Calendar';

  String _monthYearLabel(DateTime dt) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  String _weekLabel(DateTime dt) {
    final weekStart = dt.subtract(Duration(days: dt.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 6));
    return '${weekStart.day} - ${weekEnd.day}';
  }
}

/// Calendar view mode.
enum CalendarViewMode { month, week }

/// Toggle between month and week view.
class _ViewModeToggle extends StatelessWidget {
  const _ViewModeToggle({required this.mode, required this.onChanged});

  final CalendarViewMode mode;
  final ValueChanged<CalendarViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<CalendarViewMode>(
      segments: const [
        ButtonSegment(
          value: CalendarViewMode.month,
          icon: Icon(Icons.calendar_view_month, size: 18),
        ),
        ButtonSegment(
          value: CalendarViewMode.week,
          icon: Icon(Icons.calendar_view_week, size: 18),
        ),
      ],
      selected: {mode},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

/// Month calendar grid.
class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.focusedDate,
    required this.eventsByDate,
    required this.selectedDate,
    required this.onDaySelected,
  });

  final DateTime focusedDate;
  final Map<DateTime, List<Event>> eventsByDate;
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firstOfMonth = DateTime(focusedDate.year, focusedDate.month);
    final firstWeekday = firstOfMonth.weekday; // 1=Mon, 7=Sun
    final daysInMonth =
        DateTime(focusedDate.year, focusedDate.month + 1, 0).day;
    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      children: [
        // Weekday header
        Row(
          children: weekdays
              .map(
                (d) => Expanded(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Text(
                      d,
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        // Calendar grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
            ),
            itemCount: (firstWeekday - 1) + daysInMonth,
            itemBuilder: (context, index) {
              if (index < firstWeekday - 1) {
                return const SizedBox.shrink();
              }
              final day = index - (firstWeekday - 1) + 1;
              final date = DateTime(focusedDate.year, focusedDate.month, day);
              final dateKey = DateTime(date.year, date.month, date.day);
              final events = eventsByDate[dateKey] ?? [];
              final isToday = dateKey == todayKey;
              final isSelected = selectedDate != null &&
                  dateKey ==
                      DateTime(
                        selectedDate!.year,
                        selectedDate!.month,
                        selectedDate!.day,
                      );

              return _CalendarDayCell(
                date: date,
                events: events,
                isToday: isToday,
                isSelected: isSelected,
                onTap: () => onDaySelected(date),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Week calendar view.
class _WeekCalendar extends StatelessWidget {
  const _WeekCalendar({
    required this.focusedDate,
    required this.eventsByDate,
    required this.selectedDate,
    required this.onDaySelected,
  });

  final DateTime focusedDate;
  final Map<DateTime, List<Event>> eventsByDate;
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weekStart =
        focusedDate.subtract(Duration(days: focusedDate.weekday - 1));
    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      children: [
        Row(
          children: weekdays
              .map(
                (d) => Expanded(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Text(
                      d,
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            itemCount: 7,
            itemBuilder: (context, index) {
              final date = weekStart.add(Duration(days: index));
              final dateKey = DateTime(date.year, date.month, date.day);
              final events = eventsByDate[dateKey] ?? [];
              final isToday = dateKey == todayKey;
              final isSelected = selectedDate != null &&
                  dateKey ==
                      DateTime(
                        selectedDate!.year,
                        selectedDate!.month,
                        selectedDate!.day,
                      );

              return _WeekDayRow(
                date: date,
                events: events,
                isToday: isToday,
                isSelected: isSelected,
                onTap: () => onDaySelected(date),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A single day cell in the month calendar.
class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.events,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime date;
  final List<Event> events;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color:
              isSelected ? AppColors.roleStudent.withValues(alpha: 0.15) : null,
          borderRadius: AppRadius.mdAll,
          border: isToday
              ? Border.all(color: AppColors.roleStudent, width: 2)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                color: isToday ? AppColors.roleStudent : null,
              ),
            ),
            if (events.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    events.length > 3 ? 3 : events.length,
                    (_) => Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: const BoxDecoration(
                        color: AppColors.roleStudent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A day row in the week calendar.
class _WeekDayRow extends StatelessWidget {
  const _WeekDayRow({
    required this.date,
    required this.events,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime date;
  final List<Event> events;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        margin: const EdgeInsets.only(bottom: AppSpacing.xs),
        decoration: BoxDecoration(
          color:
              isSelected ? AppColors.roleStudent.withValues(alpha: 0.1) : null,
          borderRadius: AppRadius.mdAll,
          border: Border.all(
            color: isToday
                ? AppColors.roleStudent
                : theme.colorScheme.outlineVariant,
            width: isToday ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: Column(
                children: [
                  Text(
                    '${date.day}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isToday ? AppColors.roleStudent : null,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: events.isEmpty
                  ? Text(
                      'No events',
                      style: AppTypography.caption
                          .copyWith(color: theme.colorScheme.onSurfaceVariant),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: events
                          .map(
                            (e) => Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.roleStudent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Flexible(
                                    child: Text(
                                      e.title,
                                      style: theme.textTheme.bodySmall,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet showing events for a specific day.
class _DayEventsSheet extends StatelessWidget {
  const _DayEventsSheet({
    required this.date,
    required this.events,
    required this.onEventTap,
  });

  final DateTime date;
  final List<Event> events;
  final ValueChanged<Event> onEventTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.4,
      maxChildSize: 0.7,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatDate(date),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              if (events.isEmpty)
                Text(
                  'No events on this day',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          onTap: () => onEventTap(event),
                          leading: const Icon(
                            Icons.event,
                            color: AppColors.roleStudent,
                          ),
                          title: Text(event.title),
                          subtitle: Text(_formatTime(event.startDate)),
                          trailing: const Icon(Icons.chevron_right),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'event_repository.dart';

/// Event detail screen showing full event information and RSVP count.
///
/// Displays the event title, date/time, venue (or virtual link),
/// description, category, event type, max attendees, organizer, and
/// featured image. Includes an "RSVP" button (placeholder) and a
/// "Join Virtual" button for virtual events.
class EventDetailScreen extends ConsumerStatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  Event? _event;
  bool _isLoading = true;
  String? _error;
  bool _hasRsvped = false;

  @override
  void initState() {
    super.initState();
    _loadEvent();
  }

  Future<void> _loadEvent() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repo = ref.read(eventRepositoryProvider);
      final event = await repo.fetchById(widget.eventId);
      final hasRsvped = await repo.hasRsvped(widget.eventId);

      setState(() {
        _event = event;
        _hasRsvped = hasRsvped;
        _isLoading = false;
        if (event == null) {
          _error = 'Event not found';
        }
      });
    } on Exception catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _rsvp() async {
    final repo = ref.read(eventRepositoryProvider);
    try {
      if (_hasRsvped) {
        await repo.cancelRsvp(widget.eventId);
        setState(() => _hasRsvped = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('RSVP cancelled'), duration: Duration(seconds: 1)),
          );
        }
      } else {
        await repo.rsvp(widget.eventId);
        setState(() => _hasRsvped = true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('RSVP confirmed!'), duration: Duration(seconds: 1)),
          );
        }
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update RSVP: $e')),
        );
      }
    }
  }

  Future<void> _joinVirtual() async {
    if (_event?.virtualLink == null) return;
    final uri = Uri.parse(_event!.virtualLink!);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open virtual link')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Event Details')),
      body: _buildBody(theme),
      bottomNavigationBar: _event != null ? _buildActionBar(theme) : null,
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
            Text(_error!, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: _loadEvent, child: const Text('Retry')),
          ],
        ),
      );
    }

    final event = _event!;
    return RefreshIndicator(
      onRefresh: _loadEvent,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildHeader(event, theme),
          const SizedBox(height: AppSpacing.md),
          _buildDateTimeSection(event, theme),
          const SizedBox(height: AppSpacing.md),
          _buildDescriptionSection(event, theme),
          const SizedBox(height: AppSpacing.md),
          _buildDetailsSection(event, theme),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildHeader(Event event, ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (event.featuredImageUrl != null)
              ClipRRect(
                borderRadius: AppRadius.mdAll,
                child: Image.network(
                  event.featuredImageUrl!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => Container(
                    height: 180,
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: const Icon(Icons.broken_image, size: 48),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    event.title,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                if (event.isFeatured)
                  const Icon(Icons.star, color: AppColors.roleStudent),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                _InfoChip(
                  icon: Icons.category,
                  label: event.category,
                ),
                _InfoChip(
                  icon: Icons.event,
                  label: _formatLabel(event.eventType),
                ),
                if (event.isVirtual)
                  const _InfoChip(
                    icon: Icons.videocam,
                    label: 'Virtual',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTimeSection(Event event, ThemeData theme) {
    return _DetailSection(
      title: 'Date & Time',
      icon: Icons.schedule,
      children: [
        _DetailRow(
          icon: Icons.calendar_today_outlined,
          label: 'Starts',
          value: _formatDateTime(event.startDate),
        ),
        _DetailRow(
          icon: Icons.event_available,
          label: 'Ends',
          value: _formatDateTime(event.endDate),
        ),
        _DetailRow(
          icon: Icons.access_time,
          label: 'Duration',
          value: _formatDuration(event.startDate, event.endDate),
        ),
      ],
    );
  }

  Widget _buildDescriptionSection(Event event, ThemeData theme) {
    if (event.description == null || event.description!.isEmpty) {
      return const SizedBox.shrink();
    }
    return _DetailSection(
      title: 'About',
      icon: Icons.info_outline,
      children: [
        Text(
          event.description!,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _buildDetailsSection(Event event, ThemeData theme) {
    return _DetailSection(
      title: 'Details',
      icon: Icons.details,
      children: [
        if (event.venue != null)
          _DetailRow(
            icon: event.isVirtual
                ? Icons.videocam_outlined
                : Icons.location_on_outlined,
            label: event.isVirtual ? 'Virtual Platform' : 'Venue',
            value: event.venue!,
          ),
        if (event.maxAttendees != null)
          _DetailRow(
            icon: Icons.people_outlined,
            label: 'Max Attendees',
            value: '${event.maxAttendees}',
          ),
        if (event.organizerId != null)
          _DetailRow(
            icon: Icons.person_outline,
            label: 'Organizer',
            value: event.organizerId!,
          ),
      ],
    );
  }

  Widget _buildActionBar(ThemeData theme) {
    final event = _event!;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _rsvp,
                icon: Icon(
                  _hasRsvped ? Icons.check_circle : Icons.event_available,
                ),
                label: Text(_hasRsvped ? 'Going' : 'RSVP'),
              ),
            ),
            if (event.isVirtual && event.virtualLink != null) ...[
              const SizedBox(width: AppSpacing.sm),
              FilledButton.tonalIcon(
                onPressed: _joinVirtual,
                icon: const Icon(Icons.videocam),
                label: const Text('Join'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${days[dt.weekday - 1]}, ${months[dt.month - 1]} ${dt.day}, '
        '${dt.year} at $hour:$minute $period';
  }

  String _formatDuration(DateTime start, DateTime end) {
    final diff = end.difference(start);
    if (diff.inHours > 0) {
      final h = diff.inHours;
      final m = diff.inMinutes % 60;
      return m > 0 ? '$h hour(s) $m minute(s)' : '$h hour(s)';
    }
    return '${diff.inMinutes} minute(s)';
  }

  String _formatLabel(String type) {
    return type[0].toUpperCase() + type.substring(1);
  }
}

/// A titled section with icon and list of children.
class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A label-value row with an icon.
class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.caption
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small info chip with icon and label.
class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style:
                AppTypography.label.copyWith(color: theme.colorScheme.primary),
          ),
        ],
      ),
    );
  }
}

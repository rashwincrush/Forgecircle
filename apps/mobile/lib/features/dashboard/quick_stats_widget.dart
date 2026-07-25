import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'dashboard_stats_repository.dart';

/// A horizontal row of quick-stat cards showing counts for jobs,
/// events, and notifications (messages).
///
/// Each card shows an icon, a count, and a label. The cards are
/// role-agnostic — the same three stats are shown to all users
/// (jobs, events, messages). Role-specific stats are shown in the
/// role-specific dashboard layouts (CIRCLE-408).
class QuickStatsRow extends StatelessWidget {
  const QuickStatsRow({
    super.key,
    required this.stats,
    this.onTapJobs,
    this.onTapEvents,
    this.onTapMessages,
  });

  final DashboardStats stats;
  final VoidCallback? onTapJobs;
  final VoidCallback? onTapEvents;
  final VoidCallback? onTapMessages;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.work_outline,
            count: stats.jobs,
            label: 'Jobs',
            color: AppColors.roleEmployer,
            onTap: onTapJobs,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatCard(
            icon: Icons.event_outlined,
            count: stats.events,
            label: 'Events',
            color: AppColors.roleStudent,
            onTap: onTapEvents,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatCard(
            icon: Icons.notifications_outlined,
            count: stats.notifications,
            label: 'Messages',
            color: AppColors.roleAlumni,
            onTap: onTapMessages,
          ),
        ),
      ],
    );
  }
}

/// A secondary row of stats shown for specific roles (connections,
/// groups, applications, mentors).
class SecondaryStatsRow extends StatelessWidget {
  const SecondaryStatsRow({
    super.key,
    required this.stats,
    required this.items,
  });

  final DashboardStats stats;
  final List<SecondaryStatItem> items;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final item = items[index];
          return _StatChip(
            icon: item.icon,
            count: item.countGetter(stats),
            label: item.label,
            color: item.color,
          );
        },
      ),
    );
  }
}

/// Describes a secondary stat to show in the horizontal scroll row.
class SecondaryStatItem {
  const SecondaryStatItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.countGetter,
  });

  final IconData icon;
  final String label;
  final Color color;
  final int Function(DashboardStats stats) countGetter;
}

/// A compact stat card with icon, count, and label.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final int count;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(color: color.withValues(alpha: 0.2)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '$count',
                style: AppTypography.headline.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A compact chip-style stat for the secondary horizontal scroll row.
class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$count',
                style: AppTypography.title.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

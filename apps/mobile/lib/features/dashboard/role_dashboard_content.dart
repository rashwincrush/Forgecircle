import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_typography.dart';
import '../auth/user_role.dart';
import 'dashboard_stats_repository.dart';

/// Role-specific content section shown below the quick actions on the
/// dashboard.
///
/// Each role gets a different layout:
/// - **Alumni**: Recent activity feed + upcoming events
/// - **Student**: Recommended jobs + mentorship opportunities
/// - **Placement Officer**: Posted jobs summary + recent applications
/// - **Employer**: Posted jobs summary + recent applications
/// - **Admin**: System overview + pending approvals
/// - **Super Admin**: System overview + audit log summary
///
/// The content uses the cached [DashboardStats] to show relevant counts
/// and "coming soon" placeholders for features not yet implemented.
class RoleDashboardContent extends ConsumerWidget {
  const RoleDashboardContent({
    super.key,
    required this.role,
    required this.accent,
  });

  final UserRole role;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);

    return statsAsync.when(
      data: (stats) => _buildContent(context, stats),
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildContent(BuildContext context, DashboardStats stats) {
    return switch (role) {
      UserRole.alumni => _AlumniContent(stats: stats, accent: accent),
      UserRole.student => _StudentContent(stats: stats, accent: accent),
      UserRole.placementOfficer =>
        _OfficerContent(stats: stats, accent: accent),
      UserRole.employer => _EmployerContent(stats: stats, accent: accent),
      UserRole.admin => _AdminContent(stats: stats, accent: accent),
      UserRole.instituteAdmin => _SuperAdminContent(stats: stats, accent: accent),
    };
  }
}

// ── Shared section card ────────────────────────────────────────────────

/// A titled section card with a list of content rows.
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.children,
    this.actionLabel,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final List<Widget> children;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(color: accent.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: accent),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                if (actionLabel != null)
                  Text(
                    actionLabel!,
                    style: AppTypography.label.copyWith(color: accent),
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

/// A single content row with icon, title, subtitle, and trailing value.
class _ContentRow extends StatelessWidget {
  const _ContentRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.color,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: color ?? theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyMedium),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppTypography.caption.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: AppTypography.title.copyWith(color: color),
            ),
        ],
      ),
    );
  }
}

/// A "coming soon" placeholder row.
class _ComingSoonRow extends StatelessWidget {
  const _ComingSoonRow({this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(
            Icons.hourglass_empty,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            label ?? 'Coming soon',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Alumni ─────────────────────────────────────────────────────────────

class _AlumniContent extends StatelessWidget {
  const _AlumniContent({required this.stats, required this.accent});

  final DashboardStats stats;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          title: 'Your Network',
          icon: Icons.people_outline,
          accent: accent,
          actionLabel: 'View all',
          children: [
            _ContentRow(
              icon: Icons.link,
              title: 'Connections',
              trailing: '${stats.connections}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.group_outlined,
              title: 'Groups joined',
              trailing: '${stats.groups}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.school,
              title: 'Available mentors',
              trailing: '${stats.mentors}',
              color: accent,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: 'Upcoming Events',
          icon: Icons.event_outlined,
          accent: accent,
          actionLabel: 'View all',
          children: stats.events > 0
              ? [
                  _ContentRow(
                    icon: Icons.event,
                    title: 'Upcoming events',
                    subtitle: 'Tap to browse',
                    trailing: '${stats.events}',
                    color: accent,
                  ),
                ]
              : [const _ComingSoonRow(label: 'No upcoming events')],
        ),
      ],
    );
  }
}

// ── Student ────────────────────────────────────────────────────────────

class _StudentContent extends StatelessWidget {
  const _StudentContent({required this.stats, required this.accent});

  final DashboardStats stats;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          title: 'Opportunities',
          icon: Icons.work_outline,
          accent: accent,
          actionLabel: 'Browse',
          children: [
            _ContentRow(
              icon: Icons.work,
              title: 'Open jobs',
              trailing: '${stats.jobs}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.school,
              title: 'Mentors available',
              trailing: '${stats.mentors}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.event,
              title: 'Upcoming events',
              trailing: '${stats.events}',
              color: accent,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: 'Your Applications',
          icon: Icons.assignment_outlined,
          accent: accent,
          actionLabel: 'View all',
          children: stats.applications > 0
              ? [
                  _ContentRow(
                    icon: Icons.assignment,
                    title: 'Applications submitted',
                    trailing: '${stats.applications}',
                    color: accent,
                  ),
                ]
              : [const _ComingSoonRow(label: 'No applications yet')],
        ),
      ],
    );
  }
}

// ── Placement Officer ──────────────────────────────────────────────────

class _OfficerContent extends StatelessWidget {
  const _OfficerContent({required this.stats, required this.accent});

  final DashboardStats stats;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          title: 'Job Postings',
          icon: Icons.post_add,
          accent: accent,
          actionLabel: 'Manage',
          children: [
            _ContentRow(
              icon: Icons.work,
              title: 'Active jobs',
              trailing: '${stats.jobs}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.people_alt_outlined,
              title: 'Total applications',
              trailing: '${stats.applications}',
              color: accent,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: 'Analytics',
          icon: Icons.analytics_outlined,
          accent: accent,
          children: const [
            _ComingSoonRow(label: 'Placement analytics coming soon'),
          ],
        ),
      ],
    );
  }
}

// ── Employer ───────────────────────────────────────────────────────────

class _EmployerContent extends StatelessWidget {
  const _EmployerContent({required this.stats, required this.accent});

  final DashboardStats stats;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          title: 'Your Job Postings',
          icon: Icons.post_add,
          accent: accent,
          actionLabel: 'Manage',
          children: [
            _ContentRow(
              icon: Icons.work,
              title: 'Active jobs',
              trailing: '${stats.jobs}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.people_alt_outlined,
              title: 'Applications received',
              trailing: '${stats.applications}',
              color: accent,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: 'Company',
          icon: Icons.business_outlined,
          accent: accent,
          children: const [
            _ComingSoonRow(label: 'Company profile coming soon'),
          ],
        ),
      ],
    );
  }
}

// ── Admin ──────────────────────────────────────────────────────────────

class _AdminContent extends StatelessWidget {
  const _AdminContent({required this.stats, required this.accent});

  final DashboardStats stats;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          title: 'Platform Overview',
          icon: Icons.dashboard_outlined,
          accent: accent,
          children: [
            _ContentRow(
              icon: Icons.work,
              title: 'Total jobs',
              trailing: '${stats.jobs}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.event,
              title: 'Total events',
              trailing: '${stats.events}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.group_outlined,
              title: 'Active groups',
              trailing: '${stats.groups}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.school,
              title: 'Active mentors',
              trailing: '${stats.mentors}',
              color: accent,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: 'Moderation',
          icon: Icons.security_outlined,
          accent: accent,
          children: const [
            _ComingSoonRow(label: 'Moderation queue coming soon'),
          ],
        ),
      ],
    );
  }
}

// ── Super Admin ────────────────────────────────────────────────────────

class _SuperAdminContent extends StatelessWidget {
  const _SuperAdminContent({required this.stats, required this.accent});

  final DashboardStats stats;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          title: 'System Overview',
          icon: Icons.dns_outlined,
          accent: accent,
          children: [
            _ContentRow(
              icon: Icons.work,
              title: 'Total jobs',
              trailing: '${stats.jobs}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.event,
              title: 'Total events',
              trailing: '${stats.events}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.group_outlined,
              title: 'Total groups',
              trailing: '${stats.groups}',
              color: accent,
            ),
            _ContentRow(
              icon: Icons.notifications_outlined,
              title: 'Unread notifications',
              trailing: '${stats.notifications}',
              color: accent,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: 'Audit Log',
          icon: Icons.history,
          accent: accent,
          children: const [
            _ComingSoonRow(label: 'Audit log coming soon'),
          ],
        ),
      ],
    );
  }
}

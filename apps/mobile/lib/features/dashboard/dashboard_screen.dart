import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/auth/user_role_resolver.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/offline_banner.dart';
import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_repository.dart';
import '../auth/user_role.dart';
import 'dashboard_stats_repository.dart';
import 'dashboard_sync_service.dart';
import 'quick_stats_widget.dart';
import 'role_dashboard_content.dart';
import 'sync_status_badge.dart';

/// Role-aware dashboard shown after authentication.
///
/// Displays the current user's email, resolved role (with accent color),
/// and a sign-out button. The quick-action tiles adapt to the role so
/// each user sees actions relevant to them.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, this.role});

  /// Optional role override. When null, the role is resolved from the
  /// authenticated user's metadata via [UserRoleResolver].
  final UserRole? role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateProvider);
    final authState = authAsync.maybeWhen(
      data: (state) => state,
      orElse: () => const AuthLoading(),
    );
    final user = authState is AuthAuthenticated ? authState.user : null;
    final resolvedRole = role ?? UserRoleResolver.resolve(user);
    final accent = AppColors.roleAccent(resolvedRole.value);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dashboardTitle),
        actions: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: SyncStatusBadge(),
          ),
          IconButton(
            icon: const Icon(Icons.link),
            tooltip: 'Linked Accounts',
            onPressed: () => context.go('/settings/account-linking'),
          ),
          IconButton(
            icon: const Icon(Icons.fingerprint),
            tooltip: 'Biometric Unlock',
            onPressed: () => context.go('/settings/biometric'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: l10n.dashboardSignOut,
            onPressed: () => _handleSignOut(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _handleRefresh(context, ref, user?.id),
          child: Padding(
            padding: AppSpacing.page,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Offline banner (shown only when device is offline) ──
                const OfflineBanner(),
                // ── Welcome header with role badge ──────────────────────
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: accent,
                      child: Icon(
                        _roleIcon(resolvedRole),
                        color: AppColors.onPrimary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.dashboardWelcome,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            user?.email ?? 'Authenticated user',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    _RoleBadge(role: resolvedRole, accent: accent),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                // ── Quick stats row ─────────────────────────────────────
                _buildStatsSection(context, ref, theme, resolvedRole),
                const SizedBox(height: AppSpacing.xl),
                // ── Role-specific quick actions ─────────────────────────
                Text(
                  'Quick Actions',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // Quick actions grid (fixed height, 2 rows × 2 columns)
                SizedBox(
                  height: 220,
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSpacing.md,
                    crossAxisSpacing: AppSpacing.md,
                    childAspectRatio: 1.1,
                    physics: const NeverScrollableScrollPhysics(),
                    children: _quickActions(resolvedRole, accent),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                // ── Role-specific content sections ──────────────────────
                Text(
                  'Overview',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                RoleDashboardContent(role: resolvedRole, accent: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _quickActions(UserRole role, Color accent) {
    return switch (role) {
      UserRole.alumni => [
          _QuickActionTile(
            icon: Icons.people_outline,
            label: 'Network',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.work_outline,
            label: 'Jobs Board',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.event_outlined,
            label: 'Events',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.school,
            label: 'Mentorship',
            accent: accent,
          ),
        ],
      UserRole.student => [
          _QuickActionTile(
            icon: Icons.work_outline,
            label: 'Find Jobs',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.people_outline,
            label: 'Connect',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.event_outlined,
            label: 'Events',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.school,
            label: 'Find a Mentor',
            accent: accent,
          ),
        ],
      UserRole.placementOfficer => [
          _QuickActionTile(
            icon: Icons.post_add,
            label: 'Post a Job',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.people_alt_outlined,
            label: 'Applications',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.analytics_outlined,
            label: 'Analytics',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.event_outlined,
            label: 'Events',
            accent: accent,
          ),
        ],
      UserRole.employer => [
          _QuickActionTile(
            icon: Icons.post_add,
            label: 'Post a Job',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.people_alt_outlined,
            label: 'Applications',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.business_outlined,
            label: 'Company Profile',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.analytics_outlined,
            label: 'Analytics',
            accent: accent,
          ),
        ],
      UserRole.admin => [
          _QuickActionTile(
            icon: Icons.people_alt_outlined,
            label: 'Users',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.flag_outlined,
            label: 'Reports',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.security_outlined,
            label: 'Moderation',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.settings_outlined,
            label: 'Settings',
            accent: accent,
          ),
        ],
      UserRole.instituteAdmin => [
          _QuickActionTile(
            icon: Icons.people_alt_outlined,
            label: 'All Users',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.dns_outlined,
            label: 'System',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.security_outlined,
            label: 'Security',
            accent: accent,
          ),
          _QuickActionTile(
            icon: Icons.analytics_outlined,
            label: 'Audit Log',
            accent: accent,
          ),
        ],
    };
  }

  Widget _buildStatsSection(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    UserRole resolvedRole,
  ) {
    final statsAsync = ref.watch(dashboardStatsProvider);

    return statsAsync.when(
      data: (stats) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuickStatsRow(
            stats: stats,
            onTapJobs: () => _showComingSoon(context, 'Jobs'),
            onTapEvents: () => _showComingSoon(context, 'Events'),
            onTapMessages: () => _showComingSoon(context, 'Messages'),
          ),
          if (_secondaryStatsForRole(resolvedRole).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            SecondaryStatsRow(
              stats: stats,
              items: _secondaryStatsForRole(resolvedRole),
            ),
          ],
        ],
      ),
      loading: () => const SizedBox(
        height: 90,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (error, stack) => SizedBox(
        height: 90,
        child: Center(
          child: Text(
            'Stats unavailable',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  /// Returns role-specific secondary stats for the horizontal scroll row.
  List<SecondaryStatItem> _secondaryStatsForRole(UserRole role) {
    return switch (role) {
      UserRole.alumni => [
          const SecondaryStatItem(
            icon: Icons.people_outline,
            label: 'Connections',
            color: AppColors.roleAlumni,
            countGetter: _getConnections,
          ),
          const SecondaryStatItem(
            icon: Icons.group_outlined,
            label: 'Groups',
            color: AppColors.roleAlumni,
            countGetter: _getGroups,
          ),
          const SecondaryStatItem(
            icon: Icons.school,
            label: 'Mentors',
            color: AppColors.roleAlumni,
            countGetter: _getMentors,
          ),
        ],
      UserRole.student => [
          const SecondaryStatItem(
            icon: Icons.people_outline,
            label: 'Connections',
            color: AppColors.roleStudent,
            countGetter: _getConnections,
          ),
          const SecondaryStatItem(
            icon: Icons.school,
            label: 'Mentors',
            color: AppColors.roleStudent,
            countGetter: _getMentors,
          ),
        ],
      UserRole.placementOfficer => [
          const SecondaryStatItem(
            icon: Icons.post_add,
            label: 'Jobs',
            color: AppColors.rolePlacementOfficer,
            countGetter: _getJobs,
          ),
          const SecondaryStatItem(
            icon: Icons.people_alt_outlined,
            label: 'Applications',
            color: AppColors.rolePlacementOfficer,
            countGetter: _getApplications,
          ),
        ],
      UserRole.employer => [
          const SecondaryStatItem(
            icon: Icons.post_add,
            label: 'Jobs',
            color: AppColors.roleEmployer,
            countGetter: _getJobs,
          ),
          const SecondaryStatItem(
            icon: Icons.people_alt_outlined,
            label: 'Applications',
            color: AppColors.roleEmployer,
            countGetter: _getApplications,
          ),
        ],
      UserRole.admin => [
          const SecondaryStatItem(
            icon: Icons.group_outlined,
            label: 'Groups',
            color: AppColors.roleAdmin,
            countGetter: _getGroups,
          ),
          const SecondaryStatItem(
            icon: Icons.people_outline,
            label: 'Mentors',
            color: AppColors.roleAdmin,
            countGetter: _getMentors,
          ),
        ],
      UserRole.instituteAdmin => [
          const SecondaryStatItem(
            icon: Icons.group_outlined,
            label: 'Groups',
            color: AppColors.roleSuperAdmin,
            countGetter: _getGroups,
          ),
          const SecondaryStatItem(
            icon: Icons.people_outline,
            label: 'Mentors',
            color: AppColors.roleSuperAdmin,
            countGetter: _getMentors,
          ),
        ],
    };
  }

  void _showComingSoon(BuildContext context, String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label — coming soon')),
    );
  }

  // Static count getters for SecondaryStatItem.
  static int _getConnections(DashboardStats s) => s.connections;
  static int _getGroups(DashboardStats s) => s.groups;
  static int _getMentors(DashboardStats s) => s.mentors;
  static int _getJobs(DashboardStats s) => s.jobs;
  static int _getApplications(DashboardStats s) => s.applications;

  IconData _roleIcon(UserRole role) {
    return switch (role) {
      UserRole.alumni => Icons.school,
      UserRole.student => Icons.menu_book,
      UserRole.placementOfficer => Icons.work_outline,
      UserRole.employer => Icons.business,
      UserRole.admin => Icons.admin_panel_settings,
      UserRole.instituteAdmin => Icons.shield,
    };
  }

  Future<void> _handleRefresh(
    BuildContext context,
    WidgetRef ref,
    String? userId,
  ) async {
    final syncService = ref.read(dashboardSyncServiceProvider);
    final result = await syncService.syncAll(userId: userId);
    if (context.mounted && !result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Refresh failed — showing cached data'),
          duration: Duration(seconds: 2),
        ),
      );
    } else if (context.mounted && result.totalSynced > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Synced ${result.totalSynced} records'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _handleSignOut(BuildContext context, WidgetRef ref) async {
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.signOut();
    } on Exception catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).dashboardSignOutFailed,
            ),
          ),
        );
      }
    }
  }
}

/// A small pill-shaped badge showing the role label in the role's
/// accent color.
class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role, required this.accent});

  final UserRole role;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Text(
        role.label,
        style: AppTypography.label.copyWith(color: accent),
      ),
    );
  }
}

/// A tappable tile showing an icon and label for a quick action.
class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.accent,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap ?? () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$label — coming soon')),
          );
        },
        child: Padding(
          padding: AppSpacing.allMd,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: accent),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                style: theme.textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

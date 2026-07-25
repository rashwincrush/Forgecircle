import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/auth/user_role_resolver.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_repository.dart';
import '../auth/user_role.dart';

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
        child: Padding(
          padding: AppSpacing.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              // ── Role-specific quick actions ─────────────────────────
              Text(
                'Quick Actions',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppSpacing.md,
                  crossAxisSpacing: AppSpacing.md,
                  childAspectRatio: 1.1,
                  children: _quickActions(resolvedRole, accent),
                ),
              ),
            ],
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
      UserRole.superAdmin => [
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

  IconData _roleIcon(UserRole role) {
    return switch (role) {
      UserRole.alumni => Icons.school,
      UserRole.student => Icons.menu_book,
      UserRole.placementOfficer => Icons.work_outline,
      UserRole.employer => Icons.business,
      UserRole.admin => Icons.admin_panel_settings,
      UserRole.superAdmin => Icons.shield,
    };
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
  });

  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: () {
          // Navigation wired in future stories.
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

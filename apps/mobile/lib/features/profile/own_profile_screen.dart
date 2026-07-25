import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'own_profile_repository.dart';

/// Screen showing the authenticated user's own profile with all sections.
///
/// Displays the user's avatar, name, role badge, verified/mentor
/// indicators, and all profile fields organized into sections: About,
/// Career, Education, Contact, Mentorship. Includes an edit button
/// that navigates to the edit profile screen.
class OwnProfileScreen extends ConsumerStatefulWidget {
  const OwnProfileScreen({super.key});

  @override
  ConsumerState<OwnProfileScreen> createState() => _OwnProfileScreenState();
}

class _OwnProfileScreenState extends ConsumerState<OwnProfileScreen> {
  Profile? _profile;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repo = ref.read(ownProfileRepositoryProvider);
      final profile = await repo.fetchOwnProfile();

      setState(() {
        _profile = profile;
        _isLoading = false;
        if (profile == null) {
          _error = 'Profile not found. Pull to sync from server.';
        }
      });
    } on Exception catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _onRefresh() async {
    final repo = ref.read(ownProfileRepositoryProvider);
    await repo.syncOwnProfile();
    await _loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          if (_profile != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Profile',
              onPressed: () async {
                await context.push('/profile/edit');
                await _loadProfile();
              },
            ),
        ],
      ),
      body: _buildBody(theme),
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
            FilledButton(onPressed: _onRefresh, child: const Text('Sync')),
          ],
        ),
      );
    }

    final profile = _profile!;
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildHeader(profile, theme),
          const SizedBox(height: AppSpacing.lg),
          _buildAboutSection(profile, theme),
          const SizedBox(height: AppSpacing.md),
          _buildCareerSection(profile, theme),
          const SizedBox(height: AppSpacing.md),
          _buildEducationSection(profile, theme),
          const SizedBox(height: AppSpacing.md),
          _buildContactSection(profile, theme),
          if (profile.isMentor) ...[
            const SizedBox(height: AppSpacing.md),
            _buildMentorshipSection(profile, theme),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildHeader(Profile profile, ThemeData theme) {
    final name = profile.fullName ??
        [profile.firstName, profile.lastName].where((s) => s != null).join(' ');
    final displayName = name.isNotEmpty ? name : profile.email;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: AppColors.roleAlumni,
                  backgroundImage: profile.avatarUrl != null
                      ? NetworkImage(profile.avatarUrl!)
                      : null,
                  child: profile.avatarUrl == null
                      ? Text(
                          _initials(displayName),
                          style: AppTypography.headline
                              .copyWith(color: AppColors.onPrimary),
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: () => context.push('/profile/edit'),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.camera_alt,
                        size: 16,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    displayName,
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ),
                if (profile.isVerified) ...[
                  const SizedBox(width: AppSpacing.xs),
                  const Icon(Icons.verified, color: AppColors.roleStudent),
                ],
              ],
            ),
            if (profile.currentPosition != null ||
                profile.currentCompany != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                [
                  profile.currentPosition,
                  profile.currentCompany,
                ].where((s) => s != null && s.isNotEmpty).join(' at '),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (profile.location != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    profile.location!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                if (profile.accountType != null)
                  _RoleChip(label: profile.accountType!),
                if (profile.isMentor)
                  const _RoleChip(
                    label: 'Mentor',
                    icon: Icons.school,
                    color: AppColors.roleAlumni,
                  ),
                if (profile.graduationYear != null)
                  _RoleChip(label: 'Class of ${profile.graduationYear}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutSection(Profile profile, ThemeData theme) {
    if (profile.bio == null || profile.bio!.isEmpty) {
      return const SizedBox.shrink();
    }
    return _DetailSection(
      title: 'About',
      icon: Icons.person_outline,
      children: [
        Text(profile.bio!, style: theme.textTheme.bodyMedium),
      ],
    );
  }

  Widget _buildCareerSection(Profile profile, ThemeData theme) {
    final hasCareer = profile.currentCompany != null ||
        profile.currentPosition != null ||
        profile.skills != null;
    if (!hasCareer) return const SizedBox.shrink();

    return _DetailSection(
      title: 'Career',
      icon: Icons.work_outline,
      children: [
        if (profile.currentPosition != null)
          _DetailRow(
            icon: Icons.badge_outlined,
            label: 'Position',
            value: profile.currentPosition!,
          ),
        if (profile.currentCompany != null)
          _DetailRow(
            icon: Icons.business_outlined,
            label: 'Company',
            value: profile.currentCompany!,
          ),
        if (profile.skills != null && profile.skills!.isNotEmpty)
          _DetailRow(
            icon: Icons.psychology_outlined,
            label: 'Skills',
            value: profile.skills!,
          ),
      ],
    );
  }

  Widget _buildEducationSection(Profile profile, ThemeData theme) {
    final hasEducation = profile.degree != null ||
        profile.major != null ||
        profile.department != null ||
        profile.graduationYear != null;
    if (!hasEducation) return const SizedBox.shrink();

    return _DetailSection(
      title: 'Education',
      icon: Icons.school,
      children: [
        if (profile.degree != null)
          _DetailRow(
            icon: Icons.menu_book_outlined,
            label: 'Degree',
            value: profile.degree!,
          ),
        if (profile.major != null)
          _DetailRow(
            icon: Icons.book_outlined,
            label: 'Major',
            value: profile.major!,
          ),
        if (profile.department != null)
          _DetailRow(
            icon: Icons.account_balance_outlined,
            label: 'Department',
            value: profile.department!,
          ),
        if (profile.graduationYear != null)
          _DetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Graduation Year',
            value: '${profile.graduationYear}',
          ),
      ],
    );
  }

  Widget _buildContactSection(Profile profile, ThemeData theme) {
    final hasContact = profile.email.isNotEmpty ||
        profile.linkedinUrl != null ||
        profile.websiteUrl != null;
    if (!hasContact) return const SizedBox.shrink();

    return _DetailSection(
      title: 'Contact',
      icon: Icons.contact_mail_outlined,
      children: [
        _DetailRow(
          icon: Icons.email_outlined,
          label: 'Email',
          value: profile.email,
        ),
        if (profile.linkedinUrl != null)
          _DetailRow(
            icon: Icons.link,
            label: 'LinkedIn',
            value: profile.linkedinUrl!,
          ),
        if (profile.websiteUrl != null)
          _DetailRow(
            icon: Icons.language,
            label: 'Website',
            value: profile.websiteUrl!,
          ),
      ],
    );
  }

  Widget _buildMentorshipSection(Profile profile, ThemeData theme) {
    return _DetailSection(
      title: 'Mentorship',
      icon: Icons.school,
      accent: AppColors.roleAlumni,
      children: [
        _DetailRow(
          icon: Icons.verified_user_outlined,
          label: 'Status',
          value: profile.mentorStatus,
        ),
        if (profile.mentorTopics != null && profile.mentorTopics!.isNotEmpty)
          _DetailRow(
            icon: Icons.topic_outlined,
            label: 'Topics',
            value: profile.mentorTopics!,
          ),
      ],
    );
  }

  String _initials(String name) {
    final parts = name.split(' ').where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

/// A titled section with icon and list of detail rows.
class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.title,
    required this.icon,
    required this.children,
    this.accent,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = accent ?? theme.colorScheme.primary;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(color: color.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: color),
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

/// A small chip showing a role or attribute.
class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.label, this.icon, this.color});

  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chipColor = color ?? theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.1),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: chipColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: chipColor),
            const SizedBox(width: 4),
          ],
          Text(label, style: AppTypography.label.copyWith(color: chipColor)),
        ],
      ),
    );
  }
}

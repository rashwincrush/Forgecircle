import 'package:flutter/material.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// A read-only card UI for displaying a group post.
///
/// Shows the author avatar, name, post time, pinned indicator,
/// title, content preview, and comment/like counts. Tapping the
/// card triggers [onTap].
class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onTap,
  });

  final GroupPost post;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(theme),
              const SizedBox(height: AppSpacing.sm),
              Text(
                post.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (post.content != null && post.content!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  post.content!,
                  style: theme.textTheme.bodyMedium,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              _buildFooter(theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.roleAlumni,
          backgroundImage: post.authorAvatarUrl != null
              ? NetworkImage(post.authorAvatarUrl!)
              : null,
          child: post.authorAvatarUrl == null
              ? Text(
                  _initials(post.authorName),
                  style:
                      AppTypography.label.copyWith(color: AppColors.onPrimary),
                )
              : null,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      post.authorName ?? 'Unknown',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (post.isPinned) ...[
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(
                      Icons.push_pin,
                      size: 14,
                      color: AppColors.roleStudent,
                    ),
                  ],
                ],
              ),
              if (post.createdAt != null)
                Text(
                  _formatTime(post.createdAt!),
                  style: AppTypography.caption
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
        _VisibilityBadge(visibility: post.visibility),
      ],
    );
  }

  Widget _buildFooter(ThemeData theme) {
    return Row(
      children: [
        Icon(
          Icons.comment_outlined,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          '${post.commentCount}',
          style: AppTypography.caption
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(width: AppSpacing.md),
        Icon(
          Icons.favorite_outline,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          '${post.likeCount}',
          style: AppTypography.caption
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const Spacer(),
        if (post.commentCount > 0 || post.likeCount > 0)
          Text(
            'Tap to view',
            style: AppTypography.caption.copyWith(
              color: theme.colorScheme.primary,
              fontSize: 11,
            ),
          ),
      ],
    );
  }

  String _initials(String? name) {
    if (name == null || name.isEmpty) return '?';
    final parts = name.split(' ').where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

/// A small badge showing the post visibility.
class _VisibilityBadge extends StatelessWidget {
  const _VisibilityBadge({required this.visibility});

  final String visibility;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (visibility) {
      'public' => (Icons.public, 'Public'),
      'tenant' => (Icons.group, 'Members'),
      'private' => (Icons.lock, 'Private'),
      _ => (Icons.help, visibility),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 12,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 2),
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

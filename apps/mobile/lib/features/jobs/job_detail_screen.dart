import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'job_repository.dart';

/// Job detail screen showing the full job description and all fields.
///
/// Displays the job title, company, location, type, salary range,
/// description, requirements, education required, deadline, and
/// application link. Includes a bookmark button and an "Apply" button
/// that opens the application URL (if available).
class JobDetailScreen extends ConsumerStatefulWidget {
  const JobDetailScreen({super.key, required this.jobId});

  final String jobId;

  @override
  ConsumerState<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends ConsumerState<JobDetailScreen> {
  Job? _job;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadJob();
  }

  Future<void> _loadJob() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repo = ref.read(jobRepositoryProvider);
      final job = await repo.fetchById(widget.jobId);

      setState(() {
        _job = job;
        _isLoading = false;
        if (job == null) {
          _error = 'Job not found';
        }
      });
    } on Exception catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _toggleBookmark() async {
    if (_job == null) return;
    final repo = ref.read(jobRepositoryProvider);
    await repo.toggleBookmark(_job!.id);
    await _loadJob();
  }

  Future<void> _apply() async {
    if (_job?.applicationUrl == null) return;
    final uri = Uri.parse(_job!.applicationUrl!);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open application link')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Job Details'),
        actions: [
          if (_job != null)
            IconButton(
              icon: Icon(
                _job!.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                color: _job!.isBookmarked ? AppColors.roleStudent : null,
              ),
              tooltip: 'Bookmark',
              onPressed: _toggleBookmark,
            ),
        ],
      ),
      body: _buildBody(theme),
      bottomNavigationBar: _job != null && _job!.applicationUrl != null
          ? _buildApplyBar(theme)
          : null,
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
            FilledButton(onPressed: _loadJob, child: const Text('Retry')),
          ],
        ),
      );
    }

    final job = _job!;
    return RefreshIndicator(
      onRefresh: _loadJob,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildHeader(job, theme),
          const SizedBox(height: AppSpacing.md),
          _buildOverviewSection(job, theme),
          const SizedBox(height: AppSpacing.md),
          _buildDescriptionSection(job, theme),
          if (job.requirements != null && job.requirements!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _buildRequirementsSection(job, theme),
          ],
          if (job.educationRequired != null) ...[
            const SizedBox(height: AppSpacing.md),
            _buildEducationSection(job, theme),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildHeader(Job job, ThemeData theme) {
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
            Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.roleEmployer,
                  child: Icon(Icons.work, color: AppColors.onPrimary),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: theme.textTheme.headlineSmall,
                      ),
                      if (job.companyName != null)
                        Text(
                          job.companyName!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (job.jobType != null)
                  _InfoChip(
                    icon: Icons.schedule,
                    label: _formatLabel(job.jobType!),
                  ),
                _InfoChip(
                  icon: Icons.location_on_outlined,
                  label: job.location,
                ),
                if (job.experienceLevel != null)
                  _InfoChip(
                    icon: Icons.trending_up,
                    label: _formatLabel(job.experienceLevel!),
                  ),
                if (job.industry != null)
                  _InfoChip(
                    icon: Icons.business_outlined,
                    label: job.industry!,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewSection(Job job, ThemeData theme) {
    return _DetailSection(
      title: 'Overview',
      icon: Icons.info_outline,
      children: [
        if (job.salaryRange != null)
          _DetailRow(
            icon: Icons.attach_money,
            label: 'Salary',
            value: job.salaryRange!,
          ),
        if (job.contactEmail != null)
          _DetailRow(
            icon: Icons.email_outlined,
            label: 'Contact',
            value: job.contactEmail!,
          ),
        if (job.deadline != null)
          _DetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Deadline',
            value: _formatDate(job.deadline!),
          ),
        if (job.createdAt != null)
          _DetailRow(
            icon: Icons.schedule_outlined,
            label: 'Posted',
            value: _formatDate(job.createdAt!),
          ),
      ],
    );
  }

  Widget _buildDescriptionSection(Job job, ThemeData theme) {
    if (job.description == null || job.description!.isEmpty) {
      return const SizedBox.shrink();
    }
    return _DetailSection(
      title: 'Description',
      icon: Icons.description_outlined,
      children: [
        Text(
          job.description!,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _buildRequirementsSection(Job job, ThemeData theme) {
    return _DetailSection(
      title: 'Requirements',
      icon: Icons.checklist_outlined,
      children: [
        Text(
          job.requirements!,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _buildEducationSection(Job job, ThemeData theme) {
    return _DetailSection(
      title: 'Education',
      icon: Icons.school,
      children: [
        Text(
          job.educationRequired!,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _buildApplyBar(ThemeData theme) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: FilledButton.icon(
          onPressed: _apply,
          icon: const Icon(Icons.open_in_new),
          label: const Text('Apply Now'),
        ),
      ),
    );
  }

  String _formatLabel(String type) {
    return type
        .split('_')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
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

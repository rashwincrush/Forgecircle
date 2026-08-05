import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'mentorship_repository.dart';

/// Screen showing the list of available mentors and the user's
/// mentorship relationships.
class MentorshipListScreen extends ConsumerStatefulWidget {
  const MentorshipListScreen({super.key});

  @override
  ConsumerState<MentorshipListScreen> createState() =>
      _MentorshipListScreenState();
}

class _MentorshipListScreenState extends ConsumerState<MentorshipListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Mentor> _mentors = [];
  List<MentorshipRelationship> _relationships = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final repo = ref.read(mentorshipRepositoryProvider);
    await repo.syncMentors();
    await repo.syncRelationships();
    final mentors = await repo.fetchMentors();
    final rels = await repo.fetchRelationships();
    setState(() {
      _mentors = mentors;
      _relationships = rels;
      _isLoading = false;
    });
  }

  Future<void> _onRefresh() async => _loadData();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mentorship'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Find a Mentor'),
            Tab(text: 'My Relationships'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildMentorsTab(),
                _buildRelationshipsTab(),
              ],
            ),
    );
  }

  Widget _buildMentorsTab() {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: _mentors.isEmpty
          ? _buildEmptyState('No mentors available yet')
          : ListView.builder(
              itemCount: _mentors.length,
              itemBuilder: (context, index) {
                final mentor = _mentors[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withAlpha(30),
                      child: const Icon(Icons.school, color: AppColors.primary),
                    ),
                    title: Text(
                      mentor.expertise ?? 'Mentor',
                      style: AppTypography.body,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (mentor.bio != null)
                          Text(mentor.bio!, maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                    trailing: ElevatedButton(
                      onPressed: () => _showRequestDialog(mentor),
                      child: const Text('Request'),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildRelationshipsTab() {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: _relationships.isEmpty
          ? _buildEmptyState('No mentorship relationships yet')
          : ListView.builder(
              itemCount: _relationships.length,
              itemBuilder: (context, index) {
                final rel = _relationships[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(
                    leading: _statusIcon(rel.status),
                    title: Text(rel.topics ?? 'Mentorship'),
                    subtitle: Text('Status: ${rel.status}'),
                  ),
                );
              },
            ),
    );
  }

  Widget _statusIcon(String? status) {
    final color = switch (status) {
      'active' => AppColors.success,
      'pending' => AppColors.warning,
      'completed' => AppColors.info,
      'declined' => AppColors.error,
      _ => AppColors.onSurfaceVariant,
    };
    return CircleAvatar(
      backgroundColor: color.withAlpha(30),
      child: Icon(Icons.handshake, color: color),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, size: 64, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(message, style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }

  void _showRequestDialog(Mentor mentor) {
    final messageController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Mentorship'),
        content: TextField(
          controller: messageController,
          decoration: const InputDecoration(
            labelText: 'Message (optional)',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final repo = ref.read(mentorshipRepositoryProvider);
              final id = await repo.requestMentorship(
                mentorId: mentor.id,
                message: messageController.text.trim().isEmpty
                    ? null
                    : messageController.text.trim(),
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(id != null ? 'Request sent!' : 'Failed to send request')),
                );
              }
            },
            child: const Text('Send Request'),
          ),
        ],
      ),
    );
  }
}

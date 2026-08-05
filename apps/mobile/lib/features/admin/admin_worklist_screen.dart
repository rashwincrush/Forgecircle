import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'admin_repository.dart';

/// Admin worklist screen showing pending profile approvals.
class AdminWorklistScreen extends ConsumerStatefulWidget {
  const AdminWorklistScreen({super.key});

  @override
  ConsumerState<AdminWorklistScreen> createState() => _AdminWorklistScreenState();
}

class _AdminWorklistScreenState extends ConsumerState<AdminWorklistScreen> {
  List<Map<String, dynamic>> _pending = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadWorklist();
  }

  Future<void> _loadWorklist() async {
    setState(() => _isLoading = true);
    final repo = ref.read(adminRepositoryProvider);
    final items = await repo.fetchWorklist();
    setState(() {
      _pending = items;
      _isLoading = false;
    });
  }

  Future<void> _approve(String profileId) async {
    final repo = ref.read(adminRepositoryProvider);
    final success = await repo.approveProfile(profileId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(success ? 'Profile approved' : 'Failed to approve')),
      );
      if (success) _loadWorklist();
    }
  }

  Future<void> _reject(String profileId) async {
    final repo = ref.read(adminRepositoryProvider);
    final success = await repo.rejectProfile(profileId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(success ? 'Profile rejected' : 'Failed to reject')),
      );
      if (success) _loadWorklist();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Worklist'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadWorklist,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadWorklist,
              child: _pending.isEmpty
                  ? _buildEmpty()
                  : ListView.builder(
                      itemCount: _pending.length,
                      itemBuilder: (context, index) {
                        final p = _pending[index];
                        final name = p['full_name'] ??
                            '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim();
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.warning.withAlpha(30),
                              child: const Icon(Icons.person, color: AppColors.warning),
                            ),
                            title: Text(name.isNotEmpty ? name : 'Unknown', style: AppTypography.body),
                            subtitle: Text('${p['email'] ?? ''} • ${p['role'] ?? ''}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.check, color: AppColors.success),
                                  onPressed: () => _approve(p['id'] as String),
                                  tooltip: 'Approve',
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, color: AppColors.error),
                                  onPressed: () => _reject(p['id'] as String),
                                  tooltip: 'Reject',
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline, size: 64, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 16),
          Text('No pending approvals', style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

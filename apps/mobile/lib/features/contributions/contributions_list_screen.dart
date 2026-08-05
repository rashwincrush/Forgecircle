import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'contributions_repository.dart';

class ContributionsListScreen extends ConsumerStatefulWidget {
  const ContributionsListScreen({super.key});

  @override
  ConsumerState<ContributionsListScreen> createState() => _ContributionsListScreenState();
}

class _ContributionsListScreenState extends ConsumerState<ContributionsListScreen> {
  List<AlumniGivingContribution> _contributions = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadContributions();
  }

  Future<void> _loadContributions() async {
    setState(() => _isLoading = true);
    final repo = ref.read(contributionsRepositoryProvider);
    await repo.syncContributions();
    final items = await repo.fetchPage();
    setState(() {
      _contributions = items;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Contributions')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadContributions,
              child: _contributions.isEmpty
                  ? _buildEmpty()
                  : ListView.builder(
                      itemCount: _contributions.length,
                      itemBuilder: (context, index) {
                        final c = _contributions[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: ListTile(
                            leading: _statusIcon(c.status),
                            title: Text(
                              '${c.currency} ${c.amount ?? '0'}',
                              style: AppTypography.body,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (c.contributedAt != null)
                                  Text(_formatDate(c.contributedAt!)),
                                if (c.paymentMethod != null)
                                  Text('Via ${c.paymentMethod}'),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  Widget _statusIcon(String? status) {
    final color = switch (status) {
      'completed' => AppColors.success,
      'pending' => AppColors.warning,
      'failed' => AppColors.error,
      _ => AppColors.onSurfaceVariant,
    };
    return CircleAvatar(
      backgroundColor: color.withAlpha(30),
      child: Icon(Icons.volunteer_activism, color: color),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.volunteer_activism_outlined, size: 64, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 16),
          Text('No contributions yet', style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

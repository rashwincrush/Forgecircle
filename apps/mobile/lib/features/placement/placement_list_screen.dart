import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'placement_repository.dart';

class PlacementListScreen extends ConsumerStatefulWidget {
  const PlacementListScreen({super.key});

  @override
  ConsumerState<PlacementListScreen> createState() => _PlacementListScreenState();
}

class _PlacementListScreenState extends ConsumerState<PlacementListScreen> {
  List<PlacementDrive> _drives = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDrives();
  }

  Future<void> _loadDrives() async {
    setState(() => _isLoading = true);
    final repo = ref.read(placementRepositoryProvider);
    await repo.syncDrives();
    final items = await repo.fetchPage();
    setState(() {
      _drives = items;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Placement Drives')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDrives,
              child: _drives.isEmpty
                  ? _buildEmpty()
                  : ListView.builder(
                      itemCount: _drives.length,
                      itemBuilder: (context, index) {
                        final d = _drives[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: ListTile(
                            leading: _statusIcon(d.status),
                            title: Text(d.title ?? 'Placement Drive', style: AppTypography.body),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (d.driveDate != null)
                                  Text(_formatDate(d.driveDate!)),
                                if (d.location != null) Text(d.location!),
                                Text('${d.eligibleCount} eligible • ${d.placedCount} placed'),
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
      'scheduled' => AppColors.info,
      'in_progress' => AppColors.warning,
      'cancelled' => AppColors.error,
      _ => AppColors.onSurfaceVariant,
    };
    return CircleAvatar(
      backgroundColor: color.withAlpha(30),
      child: Icon(Icons.school, color: color),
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
          Icon(Icons.school_outlined, size: 64, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 16),
          Text('No placement drives yet', style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

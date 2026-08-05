import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart' as db;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'notification_repository.dart';

/// Screen displaying the user's notifications list with mark-as-read
/// and pull-to-refresh.
class NotificationsListScreen extends ConsumerStatefulWidget {
  const NotificationsListScreen({super.key});

  @override
  ConsumerState<NotificationsListScreen> createState() =>
      _NotificationsListScreenState();
}

class _NotificationsListScreenState
    extends ConsumerState<NotificationsListScreen> {
  List<db.Notification> _notifications = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _nextOffset = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoading &&
        _hasMore) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    setState(() => _isLoading = true);
    final repo = ref.read(notificationRepositoryProvider);
    await repo.syncNotifications();
    final items = await repo.fetchPage(offset: 0);
    setState(() {
      _notifications = items;
      _hasMore = items.length >= NotificationRepository.pageSize;
      _nextOffset = items.length;
      _isLoading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    final repo = ref.read(notificationRepositoryProvider);
    final items = await repo.fetchPage(offset: _nextOffset);
    setState(() {
      _notifications.addAll(items);
      _hasMore = items.length >= NotificationRepository.pageSize;
      _nextOffset += items.length;
      _isLoading = false;
    });
  }

  Future<void> _onRefresh() async {
    final repo = ref.read(notificationRepositoryProvider);
    await repo.syncNotifications();
    await _loadInitial();
  }

  Future<void> _markAllRead() async {
    final repo = ref.read(notificationRepositoryProvider);
    await repo.markAllAsRead();
    await _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            onPressed: _markAllRead,
            tooltip: 'Mark all as read',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: _notifications.isEmpty && !_isLoading
            ? _buildEmptyState()
            : ListView.builder(
                controller: _scrollController,
                itemCount: _notifications.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _notifications.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final notif = _notifications[index];
                  return _NotificationTile(
                    notification: notif,
                    onTap: () => _markAsRead(notif),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _markAsRead(db.Notification notif) async {
    if (notif.isRead) return;
    final repo = ref.read(notificationRepositoryProvider);
    await repo.markAsRead(notif.id);
    await _loadInitial();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined,
              size: 64, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 16),
          Text('No notifications yet',
              style: AppTypography.body
                  .copyWith(color: AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final db.Notification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: Icon(
          _iconForType(notification.type),
          color: notification.isRead ? AppColors.onSurfaceVariant : AppColors.primary,
        ),
        title: Text(
          notification.title ?? 'Notification',
          style: TextStyle(
            fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (notification.body != null)
              Text(notification.body!, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (notification.createdAt != null)
              Text(
                _formatDate(notification.createdAt!),
                style: AppTypography.caption
                    .copyWith(color: AppColors.onSurfaceVariant),
              ),
          ],
        ),
        onTap: onTap,
        trailing: notification.isRead
            ? null
            : Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
      ),
    );
  }

  IconData _iconForType(String? type) {
    switch (type) {
      case 'message':
      case 'new_message':
        return Icons.message_outlined;
      case 'event':
      case 'event_created':
      case 'event_published':
        return Icons.event_outlined;
      case 'job':
      case 'job_posted':
      case 'job_applied':
        return Icons.work_outlined;
      case 'mentorship':
      case 'mentorship_request':
      case 'mentorship_accepted':
        return Icons.school_outlined;
      case 'group':
      case 'group_join_request':
      case 'group_join_approved':
        return Icons.group_outlined;
      case 'connection':
      case 'connection_request':
      case 'connection_accepted':
        return Icons.people_outlined;
      case 'news_published':
        return Icons.article_outlined;
      case 'profile_approved':
        return Icons.verified_outlined;
      case 'profile_rejected':
        return Icons.error_outline;
      default:
        return Icons.notifications_outlined;
    }
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

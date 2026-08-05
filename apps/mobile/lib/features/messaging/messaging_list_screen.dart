import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'messaging_repository.dart';

/// Screen showing the user's DM threads list.
class MessagingListScreen extends ConsumerStatefulWidget {
  const MessagingListScreen({super.key});

  @override
  ConsumerState<MessagingListScreen> createState() =>
      _MessagingListScreenState();
}

class _MessagingListScreenState extends ConsumerState<MessagingListScreen> {
  List<Map<String, dynamic>> _threads = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadThreads();
  }

  Future<void> _loadThreads() async {
    setState(() => _isLoading = true);
    final repo = ref.read(messagingRepositoryProvider);
    await repo.syncMessages();
    final threads = await repo.fetchThreads();
    setState(() {
      _threads = threads;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadThreads,
              child: _threads.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      itemCount: _threads.length,
                      itemBuilder: (context, index) {
                        final thread = _threads[index];
                        final messages = thread['dm_messages'] as List? ?? [];
                        final lastMessage = messages.isNotEmpty
                            ? messages.last as Map<String, dynamic>
                            : null;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primary.withAlpha(30),
                            child: const Icon(Icons.person, color: AppColors.primary),
                          ),
                          title: Text(
                            thread['title'] as String? ?? 'Conversation',
                            style: AppTypography.body,
                          ),
                          subtitle: lastMessage != null
                              ? Text(
                                  lastMessage['body'] as String? ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : null,
                          onTap: () {
                            // Navigate to thread detail (future story)
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Thread detail coming soon')),
                            );
                          },
                        );
                      },
                    ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.mail_outline, size: 64, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 16),
          Text('No messages yet',
              style: AppTypography.body.copyWith(color: AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

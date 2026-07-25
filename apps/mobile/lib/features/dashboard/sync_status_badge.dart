import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/sync/write_operation_service.dart';
import '../../core/theme/app_colors.dart';

/// Polls the pending sync queue count every 5 seconds while the app is
/// foregrounded.
///
/// Exposes the count of pending write operations that have not yet been
/// replayed to Supabase. A count > 0 means the user has offline writes
/// waiting to sync.
final pendingSyncCountProvider = StreamProvider<int>((ref) async* {
  final service = ref.read(writeOperationServiceProvider);

  // Emit immediately so the UI doesn't show a loading state for 5 seconds.
  yield await service.pendingOperationsCount();

  final controller = StreamController<int>.broadcast();
  Timer? timer;

  timer = Timer.periodic(const Duration(seconds: 5), (_) async {
    try {
      final count = await service.pendingOperationsCount();
      controller.add(count);
    } on Object {
      // Swallow polling errors — the badge is best-effort.
    }
  });

  // Also poll once immediately after the first emit.
  controller.add(await service.pendingOperationsCount());

  ref.onDispose(() {
    timer?.cancel();
    controller.close();
  });

  yield* controller.stream;
});

/// A compact badge that surfaces the pending sync count to the user.
///
/// Shows nothing when the count is 0 (everything synced). Shows a warning
/// chip with the count when there are pending writes. Tapping the chip
/// shows a tooltip explaining what "pending sync" means.
///
/// Placement: intended for the dashboard AppBar or above the quick stats.
class SyncStatusBadge extends ConsumerWidget {
  const SyncStatusBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncCount = ref.watch(pendingSyncCountProvider);

    return asyncCount.when(
      data: (count) {
        if (count <= 0) return const SizedBox.shrink();
        return _PendingChip(count: count);
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class _PendingChip extends StatelessWidget {
  const _PendingChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message:
          '$count change${count == 1 ? '' : 's'} pending sync. '
          'They will upload automatically when you are back online.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.sync_problem,
              size: 14,
              color: AppColors.warning,
            ),
            const SizedBox(width: 4),
            Text(
              '$count pending',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

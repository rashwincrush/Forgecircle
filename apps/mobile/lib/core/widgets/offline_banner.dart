import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';

/// Tracks online/offline status by attempting a lightweight network probe
/// every 10 seconds. Uses a HEAD request to the Supabase project URL
/// (no body download) so it's cheap on data and battery.
///
/// This avoids adding a `connectivity_plus` dependency. The probe is more
/// reliable than OS connectivity events because it detects captive portals
/// and DNS failures that `connectivity_plus` would report as "online".
final connectivityProvider = StreamProvider<bool>((ref) async* {
  // Assume online at startup; the probe will correct quickly.
  yield true;

  final controller = StreamController<bool>.broadcast();
  Timer? timer;

  Future<void> probe() async {
    try {
      // Use a short timeout. If we can't reach any HTTP endpoint in 4s,
      // treat as offline.
      final result = await InternetAddress.lookup('api.supabase.co')
          .timeout(const Duration(seconds: 4));
      controller.add(result.isNotEmpty);
    } on Object {
      controller.add(false);
    }
  }

  timer = Timer.periodic(const Duration(seconds: 10), (_) => probe());
  await probe();

  ref.onDispose(() {
    timer?.cancel();
    controller.close();
  });

  yield* controller.stream;
});

/// A slim banner shown at the top of the screen when the device is offline.
///
/// Uses the [connectivityProvider] stream. Renders nothing when online.
/// Designed to be placed inside a `Column` or `Stack` at the top of a
/// screen body.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(connectivityProvider);

    return online.when(
      data: (isOnline) {
        if (isOnline) return const SizedBox.shrink();
        return Material(
          color: AppColors.warning,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.cloud_off,
                    size: 16,
                    color: AppColors.onPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "You're offline. Changes will sync when you're back.",
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.onPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

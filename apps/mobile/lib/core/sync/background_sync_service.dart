// ignore_for_file: unreachable_from_main

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart' as wm;

import 'sync_engine.dart';

/// Task identifiers for the Workmanager background sync.
class SyncTasks {
  /// Periodic background sync task — runs every 15 minutes when
  /// the device is connected to the network.
  static const String periodicSync = 'forgecircle.periodic_sync';

  /// On-demand queue processing task — triggered when a write
  /// operation is enqueued while offline.
  static const String processQueue = 'forgecircle.process_queue';

  /// All registered task identifiers.
  static const List<String> all = [periodicSync, processQueue];
}

/// Callback dispatcher for the Workmanager background sync.
///
/// This is the entry point for all background work. It must be a
/// top-level function (not a class method or closure).
@pragma('vm:entry-point')
void callbackDispatcher() {
  wm.Workmanager().executeTask((taskName, inputData) async {
    try {
      // Initialize Supabase if not already initialized.
      // In a real app, this would be done via a shared initialization
      // function. For now, we assume Supabase is already initialized.
      final container = ProviderContainer();

      try {
        final syncEngine = container.read(syncEngineProvider);

        switch (taskName) {
          case SyncTasks.periodicSync:
            // Full sync: process queue + refresh all entities.
            await syncEngine.syncAll();

          case SyncTasks.processQueue:
            // Only process the write queue (don't refresh entities).
            await syncEngine.processQueue();

          default:
            // Unknown task — do nothing.
            break;
        }
      } finally {
        container.dispose();
      }

      return true;
    } on Exception {
      return false;
    }
  });
}

/// Service for managing Workmanager background sync tasks.
///
/// Provides methods for initializing the Workmanager, registering
/// periodic and on-demand sync tasks, and cancelling tasks.
class BackgroundSyncService {
  BackgroundSyncService();

  bool _isInitialized = false;

  /// Returns true if the Workmanager has been initialized.
  bool get isInitialized => _isInitialized;

  /// Initializes the Workmanager with the callback dispatcher.
  ///
  /// Must be called once at app startup (e.g., in `main()`) before
  /// any tasks can be registered.
  Future<void> initialize() async {
    if (_isInitialized) return;

    await wm.Workmanager().initialize(
      callbackDispatcher,
    );

    _isInitialized = true;
  }

  /// Registers the periodic background sync task.
  ///
  /// Runs every 15 minutes when the device is connected to the
  /// network. Performs a full sync (process queue + refresh
  /// entities).
  Future<void> registerPeriodicSync() async {
    if (!_isInitialized) await initialize();

    await wm.Workmanager().registerPeriodicTask(
      SyncTasks.periodicSync,
      SyncTasks.periodicSync,
      frequency: const Duration(minutes: 15),
      constraints: wm.Constraints(
        networkType: wm.NetworkType.connected,
      ),
      existingWorkPolicy: wm.ExistingWorkPolicy.keep,
      initialDelay: const Duration(minutes: 1),
    );
  }

  /// Registers an on-demand queue processing task.
  ///
  /// This is triggered when a write operation is enqueued while
  /// offline. Only processes the write queue (does not refresh
  /// entities). Uses exponential backoff for retries.
  Future<void> registerQueueProcessing({
    Duration initialDelay = const Duration(seconds: 30),
  }) async {
    if (!_isInitialized) await initialize();

    await wm.Workmanager().registerOneOffTask(
      SyncTasks.processQueue,
      SyncTasks.processQueue,
      initialDelay: initialDelay,
      constraints: wm.Constraints(
        networkType: wm.NetworkType.connected,
      ),
      existingWorkPolicy: wm.ExistingWorkPolicy.replace,
      backoffPolicy: wm.BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(seconds: 30),
    );
  }

  /// Cancels all registered sync tasks.
  Future<void> cancelAll() async {
    if (!_isInitialized) return;

    await wm.Workmanager().cancelAll();
  }

  /// Cancels a specific sync task by name.
  Future<void> cancel(String taskName) async {
    if (!_isInitialized) return;

    await wm.Workmanager().cancelByUniqueName(taskName);
  }
}

/// Provides a singleton [BackgroundSyncService].
final backgroundSyncServiceProvider = Provider<BackgroundSyncService>((ref) {
  return BackgroundSyncService();
});

/// Provider that auto-initializes the background sync service and
/// registers the periodic sync task when the app starts.
final backgroundSyncInitializerProvider = FutureProvider<void>((ref) async {
  final service = ref.read(backgroundSyncServiceProvider);
  await service.initialize();
  await service.registerPeriodicSync();
});

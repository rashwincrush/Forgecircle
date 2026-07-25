import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/sync/background_sync_service.dart';

void main() {
  group('SyncTasks', () {
    test('periodicSync has correct identifier', () {
      expect(SyncTasks.periodicSync, 'forgecircle.periodic_sync');
    });

    test('processQueue has correct identifier', () {
      expect(SyncTasks.processQueue, 'forgecircle.process_queue');
    });

    test('all contains both task identifiers', () {
      expect(SyncTasks.all, contains(SyncTasks.periodicSync));
      expect(SyncTasks.all, contains(SyncTasks.processQueue));
      expect(SyncTasks.all.length, 2);
    });
  });

  group('BackgroundSyncService', () {
    late BackgroundSyncService service;

    setUp(() {
      service = BackgroundSyncService();
    });

    test('isInitialized is false before initialize()', () {
      expect(service.isInitialized, isFalse);
    });

    // Note: We can't test initialize(), registerPeriodicSync(),
    // registerQueueProcessing(), cancelAll(), or cancel() in unit
    // tests because they require the Workmanager native plugin which
    // is only available on a real device/emulator. These are
    // integration-tested on-device.
  });

  group('callbackDispatcher', () {
    test('is a top-level function with vm:entry-point pragma', () {
      // The callbackDispatcher must be a top-level function annotated
      // with @pragma('vm:entry-point') so that the Workmanager can
      // find it in release mode. We verify it exists by referencing it.
      expect(callbackDispatcher, isNotNull);
    });
  });
}

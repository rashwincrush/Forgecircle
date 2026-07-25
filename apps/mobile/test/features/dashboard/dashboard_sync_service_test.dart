import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/features/dashboard/dashboard_sync_service.dart';

void main() {
  group('DashboardSyncResult', () {
    test('default values are all zero', () {
      const result = DashboardSyncResult();

      expect(result.jobsSynced, 0);
      expect(result.eventsSynced, 0);
      expect(result.notificationsSynced, 0);
      expect(result.connectionsSynced, 0);
      expect(result.groupsSynced, 0);
      expect(result.totalSynced, 0);
    });

    test('isSuccess is true when error is null', () {
      const result = DashboardSyncResult(jobsSynced: 5);

      expect(result.isSuccess, isTrue);
      expect(result.error, isNull);
    });

    test('isSuccess is false when error is non-null', () {
      const result = DashboardSyncResult(error: 'Network error');

      expect(result.isSuccess, isFalse);
      expect(result.error, 'Network error');
    });

    test('totalSynced sums all synced counts', () {
      const result = DashboardSyncResult(
        jobsSynced: 10,
        eventsSynced: 5,
        notificationsSynced: 3,
        connectionsSynced: 7,
        groupsSynced: 2,
      );

      expect(result.totalSynced, 27);
    });

    test('totalSynced is zero when all counts are zero', () {
      const result = DashboardSyncResult(error: 'Failed');

      expect(result.totalSynced, 0);
      expect(result.isSuccess, isFalse);
    });
  });
}

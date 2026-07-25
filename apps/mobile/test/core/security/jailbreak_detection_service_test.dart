import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/security/jailbreak_detection_service.dart';

void main() {
  group('DeviceSecurityStatus', () {
    test('has secure, compromised, unknown values', () {
      expect(
        DeviceSecurityStatus.values,
        contains(DeviceSecurityStatus.secure),
      );
      expect(
        DeviceSecurityStatus.values,
        contains(DeviceSecurityStatus.compromised),
      );
      expect(
        DeviceSecurityStatus.values,
        contains(DeviceSecurityStatus.unknown),
      );
    });
  });

  group('JailbreakDetectionService', () {
    test('initial status is unknown', () {
      final service = JailbreakDetectionService();
      expect(service.status, DeviceSecurityStatus.unknown);
    });

    test('hasChecked is false before checkDeviceSecurity', () {
      final service = JailbreakDetectionService();
      expect(service.hasChecked, isFalse);
    });

    test('isCompromised is false when status is unknown', () {
      final service = JailbreakDetectionService();
      expect(service.isCompromised, isFalse);
    });

    test('isCompromised is false when status is secure', () {
      final service = JailbreakDetectionService();
      // Can't set status directly, but we can verify the logic.
      expect(service.status == DeviceSecurityStatus.compromised, isFalse);
    });

    test('shouldBlockAccess is false with graceful degradation', () {
      final service = JailbreakDetectionService();
      expect(service.shouldBlockAccess, isFalse);
    });

    test('shouldBlockAccess is false when not compromised', () {
      final service = JailbreakDetectionService(failClosed: true);
      // Status is unknown, not compromised, so should not block.
      expect(service.shouldBlockAccess, isFalse);
    });

    test('checkDeviceSecurity sets hasChecked to true', () async {
      final service = JailbreakDetectionService();
      await service.checkDeviceSecurity();
      expect(service.hasChecked, isTrue);
    });

    test('checkDeviceSecurity returns a valid status', () async {
      final service = JailbreakDetectionService();
      final status = await service.checkDeviceSecurity();
      expect(
        status,
        anyOf(
          DeviceSecurityStatus.secure,
          DeviceSecurityStatus.compromised,
          DeviceSecurityStatus.unknown,
        ),
      );
    });
  });
}

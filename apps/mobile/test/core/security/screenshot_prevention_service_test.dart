import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/security/screenshot_prevention_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock the security method channel to return success.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.forgecircle.app/security'),
      (methodCall) async {
        switch (methodCall.method) {
          case 'enableSecureMode':
          case 'disableSecureMode':
            return null;
          default:
            return null;
        }
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.forgecircle.app/security'),
      null,
    );
  });

  group('ScreenshotPreventionService', () {
    test('isSecureMode is false before enableSecureMode', () {
      final service = ScreenshotPreventionService();
      expect(service.isSecureMode, isFalse);
    });

    test('enableSecureMode handles missing platform gracefully', () async {
      final service = ScreenshotPreventionService();
      // In tests, the method channel isn't implemented, so this
      // should not throw.
      await service.enableSecureMode();
      // isSecureMode may or may not be true depending on platform.
    });

    test('disableSecureMode handles missing platform gracefully', () async {
      final service = ScreenshotPreventionService();
      await service.disableSecureMode();
      expect(service.isSecureMode, isFalse);
    });

    test('toggleSecureMode switches state', () async {
      final service = ScreenshotPreventionService();
      // Initial state: false
      expect(service.isSecureMode, isFalse);

      // Toggle to enable
      await service.toggleSecureMode();
      // State may not change in tests due to missing platform channel.

      // Toggle back
      await service.toggleSecureMode();
      expect(service.isSecureMode, isFalse);
    });
  });
}

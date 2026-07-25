import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/notifications/notification_preferences_service.dart';
import 'package:forgecircle_mobile/core/notifications/push_notification_service.dart';

void main() {
  group('NotificationPreferences', () {
    test('default preferences have all types enabled', () {
      final prefs = NotificationPreferences();

      expect(prefs.enabledTypes.length, NotificationType.values.length);
      for (final type in NotificationType.values) {
        expect(prefs.isTypeEnabled(type), isTrue);
      }
    });

    test('default preferences have push/email/inApp enabled', () {
      final prefs = NotificationPreferences();

      expect(prefs.pushEnabled, isTrue);
      expect(prefs.emailEnabled, isTrue);
      expect(prefs.inAppEnabled, isTrue);
    });

    test('default preferences have quiet hours disabled', () {
      final prefs = NotificationPreferences();

      expect(prefs.quietHoursEnabled, isFalse);
      expect(prefs.quietHoursStart, isNull);
      expect(prefs.quietHoursEnd, isNull);
    });

    test('isTypeEnabled returns false for disabled types', () {
      final prefs = NotificationPreferences(
        enabledTypes: {NotificationType.message, NotificationType.jobPosted},
      );

      expect(prefs.isTypeEnabled(NotificationType.message), isTrue);
      expect(prefs.isTypeEnabled(NotificationType.jobPosted), isTrue);
      expect(prefs.isTypeEnabled(NotificationType.eventReminder), isFalse);
    });

    test('isWithinQuietHours returns false when disabled', () {
      final prefs = NotificationPreferences();
      final now = DateTime(2026, 7, 25, 23); // 11 PM

      expect(prefs.isWithinQuietHours(now), isFalse);
    });

    test('isWithinQuietHours returns true for same-day range', () {
      final prefs = NotificationPreferences(
        quietHoursEnabled: true,
        quietHoursStart: '09:00',
        quietHoursEnd: '17:00',
      );

      final within = DateTime(2026, 7, 25, 12); // noon
      final outside = DateTime(2026, 7, 25, 18); // 6 PM

      expect(prefs.isWithinQuietHours(within), isTrue);
      expect(prefs.isWithinQuietHours(outside), isFalse);
    });

    test('isWithinQuietHours returns true for overnight range', () {
      final prefs = NotificationPreferences(
        quietHoursEnabled: true,
        quietHoursStart: '22:00',
        quietHoursEnd: '07:00',
      );

      final lateNight = DateTime(2026, 7, 25, 23); // 11 PM
      final earlyMorning = DateTime(2026, 7, 25, 6); // 6 AM
      final midday = DateTime(2026, 7, 25, 12); // noon

      expect(prefs.isWithinQuietHours(lateNight), isTrue);
      expect(prefs.isWithinQuietHours(earlyMorning), isTrue);
      expect(prefs.isWithinQuietHours(midday), isFalse);
    });

    test('copyWith returns a new preferences with changes', () {
      final original = NotificationPreferences();
      final copy = original.copyWith(pushEnabled: false);

      expect(copy.pushEnabled, isFalse);
      expect(original.pushEnabled, isTrue); // original unchanged
    });
  });

  group('NotificationPreferencesService', () {
    // Note: We can't test loadPreferences/savePreferences in unit
    // tests because they require flutter_secure_storage which
    // needs platform channels. These are integration-tested
    // on-device.

    test('shouldShowNotification logic with default preferences', () {
      // Test the shouldShowNotification logic directly using
      // NotificationPreferences, since the service delegates to
      // the preferences for the actual check.
      final prefs = NotificationPreferences();

      // Default preferences: all types enabled, no quiet hours,
      // push enabled. So any notification should be shown.
      expect(prefs.pushEnabled, isTrue);
      expect(prefs.isTypeEnabled(NotificationType.message), isTrue);
      expect(prefs.isWithinQuietHours(DateTime.now()), isFalse);
    });

    test('shouldShowNotification logic with push disabled', () {
      final prefs = NotificationPreferences(pushEnabled: false);

      expect(prefs.pushEnabled, isFalse);
    });

    test('shouldShowNotification logic with type disabled', () {
      final prefs = NotificationPreferences(
        enabledTypes: {NotificationType.message},
      );

      expect(prefs.isTypeEnabled(NotificationType.message), isTrue);
      expect(prefs.isTypeEnabled(NotificationType.jobPosted), isFalse);
    });

    test('shouldShowNotification logic during quiet hours', () {
      final prefs = NotificationPreferences(
        quietHoursEnabled: true,
        quietHoursStart: '22:00',
        quietHoursEnd: '07:00',
      );

      final lateNight = DateTime(2026, 7, 25, 23);
      expect(prefs.isWithinQuietHours(lateNight), isTrue);
    });
  });
}

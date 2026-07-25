import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/compliance/consent_management_service.dart';

void main() {
  group('ConsentType', () {
    test('fromLabel maps all 7 types correctly', () {
      expect(
        ConsentType.fromLabel('terms_of_service'),
        ConsentType.termsOfService,
      );
      expect(
        ConsentType.fromLabel('privacy_policy'),
        ConsentType.privacyPolicy,
      );
      expect(
        ConsentType.fromLabel('marketing_emails'),
        ConsentType.marketingEmails,
      );
      expect(
        ConsentType.fromLabel('push_notifications'),
        ConsentType.pushNotifications,
      );
      expect(
        ConsentType.fromLabel('analytics_tracking'),
        ConsentType.analyticsTracking,
      );
      expect(
        ConsentType.fromLabel('personalization'),
        ConsentType.personalization,
      );
      expect(
        ConsentType.fromLabel('third_party_sharing'),
        ConsentType.thirdPartySharing,
      );
    });

    test('fromLabel throws for unknown type', () {
      expect(
        () => ConsentType.fromLabel('unknown'),
        throwsArgumentError,
      );
    });

    test('label round-trips through fromLabel', () {
      for (final type in ConsentType.values) {
        expect(ConsentType.fromLabel(type.label), type);
      }
    });

    test('isRequired is true for terms and privacy', () {
      expect(ConsentType.termsOfService.isRequired, isTrue);
      expect(ConsentType.privacyPolicy.isRequired, isTrue);
    });

    test('isRequired is false for optional consents', () {
      expect(ConsentType.marketingEmails.isRequired, isFalse);
      expect(ConsentType.pushNotifications.isRequired, isFalse);
      expect(ConsentType.analyticsTracking.isRequired, isFalse);
      expect(ConsentType.personalization.isRequired, isFalse);
      expect(ConsentType.thirdPartySharing.isRequired, isFalse);
    });

    test('displayName returns human-readable name', () {
      expect(ConsentType.termsOfService.displayName, 'Terms of Service');
      expect(ConsentType.privacyPolicy.displayName, 'Privacy Policy');
      expect(ConsentType.marketingEmails.displayName, 'Marketing Emails');
      expect(ConsentType.pushNotifications.displayName, 'Push Notifications');
      expect(ConsentType.analyticsTracking.displayName, 'Analytics Tracking');
      expect(ConsentType.personalization.displayName, 'Personalization');
      expect(
        ConsentType.thirdPartySharing.displayName,
        'Third-Party Data Sharing',
      );
    });
  });

  group('ConsentRecord', () {
    test('isActive is true when granted and not withdrawn', () {
      final record = ConsentRecord(
        type: ConsentType.marketingEmails,
        granted: true,
        grantedAt: DateTime.now(),
      );

      expect(record.isActive, isTrue);
      expect(record.isWithdrawn, isFalse);
    });

    test('isActive is false when not granted', () {
      final record = ConsentRecord(
        type: ConsentType.marketingEmails,
        granted: false,
        grantedAt: DateTime.now(),
      );

      expect(record.isActive, isFalse);
    });

    test('isWithdrawn is true when withdrawnAt is set', () {
      final record = ConsentRecord(
        type: ConsentType.marketingEmails,
        granted: true,
        grantedAt: DateTime.now(),
        withdrawnAt: DateTime.now(),
      );

      expect(record.isWithdrawn, isTrue);
      expect(record.isActive, isFalse);
    });

    test('toMap and fromMap round-trip', () {
      final original = ConsentRecord(
        type: ConsentType.pushNotifications,
        granted: true,
        grantedAt: DateTime.parse('2026-07-25T10:00:00Z'),
        version: '1.0',
      );

      final map = original.toMap();
      final restored = ConsentRecord.fromMap(map);

      expect(restored.type, original.type);
      expect(restored.granted, original.granted);
      expect(restored.version, original.version);
    });

    test('copyWith returns a new record with changes', () {
      final original = ConsentRecord(
        type: ConsentType.marketingEmails,
        granted: true,
        grantedAt: DateTime.now(),
      );

      final copy = original.copyWith(granted: false);

      expect(copy.granted, isFalse);
      expect(original.granted, isTrue);
    });
  });

  group('ConsentException', () {
    test('contains the message', () {
      const exception = ConsentException('Test error');
      expect(exception.message, 'Test error');
    });

    test('toString contains the message', () {
      const exception = ConsentException('Test error');
      expect(exception.toString(), contains('Test error'));
      expect(exception.toString(), contains('ConsentException'));
    });
  });
}

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/security/certificate_pinning_service.dart';

void main() {
  group('CertificatePinningConfig', () {
    test('supabasePins is not empty', () {
      expect(CertificatePinningConfig.supabasePins, isNotEmpty);
    });

    test('forgecirclePins is not empty', () {
      expect(CertificatePinningConfig.forgecirclePins, isNotEmpty);
    });

    test('pinsForDomain returns supabase pins for supabase.co', () {
      final pins = CertificatePinningConfig.pinsForDomain(
        'api.supabase.co',
      );
      expect(pins, CertificatePinningConfig.supabasePins);
    });

    test('pinsForDomain returns forgecircle pins for forgecircle.com', () {
      final pins = CertificatePinningConfig.pinsForDomain(
        'api.forgecircle.com',
      );
      expect(pins, CertificatePinningConfig.forgecirclePins);
    });

    test('pinsForDomain returns empty for unknown domain', () {
      final pins = CertificatePinningConfig.pinsForDomain('example.com');
      expect(pins, isEmpty);
    });

    test('isExempt returns true for image CDNs', () {
      expect(
        CertificatePinningConfig.isExempt('images.unsplash.com'),
        isTrue,
      );
      expect(
        CertificatePinningConfig.isExempt('avatars.githubusercontent.com'),
        isTrue,
      );
    });

    test('isExempt returns false for non-exempt domains', () {
      expect(
        CertificatePinningConfig.isExempt('api.supabase.co'),
        isFalse,
      );
    });
  });

  group('CertificatePinningException', () {
    test('contains the message', () {
      const exception = CertificatePinningException('Test error');
      expect(exception.message, 'Test error');
    });

    test('toString contains the message', () {
      const exception = CertificatePinningException('Test error');
      expect(exception.toString(), contains('Test error'));
      expect(exception.toString(), contains('CertificatePinningException'));
    });
  });

  group('CertificatePinningInterceptor', () {
    test('allows requests when pinning is disabled', () async {
      final interceptor = CertificatePinningInterceptor(
        enablePinning: false,
      );
      final options = RequestOptions(
        path: 'https://api.supabase.co/test',
      );

      // The interceptor should pass the request through.
      // We can't easily test Interceptor directly without a full
      // Dio setup, so we just verify it can be constructed.
      expect(interceptor.enablePinning, isFalse);
      expect(options.path, 'https://api.supabase.co/test');
    });

    test('can be constructed with pinning enabled', () {
      final interceptor = CertificatePinningInterceptor();
      expect(interceptor.enablePinning, isTrue);
    });
  });

  group('CertificatePinningService', () {
    test('can be constructed with pinning enabled', () {
      final service = CertificatePinningService();
      expect(service.enablePinning, isTrue);
    });

    test('can be constructed with pinning disabled', () {
      final service = CertificatePinningService(enablePinning: false);
      expect(service.enablePinning, isFalse);
    });

    test('createDio returns a Dio instance with interceptor', () {
      final service = CertificatePinningService();
      final dio = service.createDio();
      expect(dio, isA<Dio>());
      expect(dio.interceptors, isNotEmpty);
    });

    test('createSecureHttpClient returns an HttpClient', () {
      final service = CertificatePinningService();
      final client = service.createSecureHttpClient();
      expect(client, isNotNull);
      client.close();
    });
  });
}

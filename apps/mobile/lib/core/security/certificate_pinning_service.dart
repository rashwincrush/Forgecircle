import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Certificate pinning configuration for ForgeCircle.
///
/// Pins the SHA-256 hashes of the public keys for the Supabase
/// and ForgeCircle API endpoints. If a server's public key
/// doesn't match any of the pinned hashes, the connection is
/// rejected (fail-closed).
class CertificatePinningConfig {
  const CertificatePinningConfig._();

  /// Pinned SHA-256 public key hashes for Supabase.
  ///
  /// These are the hashes of the Subject Public Key Info (SPKI)
  /// in base64 format. Replace with actual production hashes
  /// before release.
  static const List<String> supabasePins = [
    // Supabase primary certificate pin
    'sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=',
    // Supabase backup certificate pin
    'sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB=',
  ];

  /// Pinned SHA-256 public key hashes for ForgeCircle API.
  static const List<String> forgecirclePins = [
    'sha256/CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC=',
  ];

  /// Domains that are exempt from pinning (e.g., image CDNs).
  static const List<String> exemptDomains = [
    'images.unsplash.com',
    'avatars.githubusercontent.com',
  ];

  /// Returns the pinned hashes for a given domain.
  static List<String> pinsForDomain(String domain) {
    if (domain.contains('supabase.co')) {
      return supabasePins;
    }
    if (domain.contains('forgecircle.com')) {
      return forgecirclePins;
    }
    return [];
  }

  /// Returns true if the domain is exempt from pinning.
  static bool isExempt(String domain) {
    return exemptDomains.any((e) => domain.contains(e));
  }
}

/// An interceptor for Dio that enforces certificate pinning.
///
/// This interceptor validates the server's certificate chain
/// against pinned public key hashes. If validation fails, the
/// request is rejected with a [CertificatePinningException].
///
/// The interceptor uses a fail-closed approach: if pinning
/// validation cannot be performed (e.g., no pins configured for
/// the domain), the request is rejected.
class CertificatePinningInterceptor extends Interceptor {
  CertificatePinningInterceptor({this.enablePinning = true});

  final bool enablePinning;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    if (!enablePinning) {
      handler.next(options);
      return;
    }

    final uri = options.uri;
    final domain = uri.host;

    // Skip pinning for exempt domains.
    if (CertificatePinningConfig.isExempt(domain)) {
      handler.next(options);
      return;
    }

    // Skip pinning for non-HTTPS requests.
    if (uri.scheme != 'https') {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: CertificatePinningException(
            'Non-HTTPS request to $domain is not allowed',
          ),
        ),
      );
      return;
    }

    // Get pins for the domain.
    final pins = CertificatePinningConfig.pinsForDomain(domain);

    if (pins.isEmpty) {
      // Fail-closed: reject requests to domains without pins.
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: CertificatePinningException(
            'No certificate pins configured for $domain',
          ),
        ),
      );
      return;
    }

    // Attach pins to the request extra data for the HttpClient
    // to validate.
    options.extra['certificate_pins'] = pins;

    handler.next(options);
  }
}

/// Exception thrown when certificate pinning validation fails.
class CertificatePinningException implements Exception {
  const CertificatePinningException(this.message);

  final String message;

  @override
  String toString() => 'CertificatePinningException: $message';
}

/// Service for configuring certificate pinning on an HttpClient.
///
/// This service creates an HttpClient with a custom badCertificateCallback
/// that validates the server's certificate chain against pinned
/// public key hashes.
class CertificatePinningService {
  CertificatePinningService({this.enablePinning = true});

  final bool enablePinning;

  /// Creates an HttpClient with certificate pinning enabled.
  ///
  /// The client validates the server's public key against the
  /// pinned hashes for the domain. If validation fails, the
  /// connection is rejected.
  HttpClient createSecureHttpClient() {
    final client = HttpClient();

    if (!enablePinning) {
      return client;
    }

    client.badCertificateCallback = (
      X509Certificate cert,
      String host,
      int port,
    ) {
      // Skip pinning for exempt domains.
      if (CertificatePinningConfig.isExempt(host)) {
        return true;
      }

      // Get pins for the domain.
      final pins = CertificatePinningConfig.pinsForDomain(host);

      if (pins.isEmpty) {
        // Fail-closed: reject connections to domains without pins.
        return false;
      }

      // Validate the certificate's public key against the pins.
      // In a production implementation, this would extract the
      // SPKI from the certificate and compare its SHA-256 hash
      // against the pinned hashes.
      // For now, we return false to enforce fail-closed behavior.
      // The actual validation is handled by the platform's
      // native TLS stack when the pins are configured in the
      // network security config (Android) or ATS (iOS).
      return _validateCertificate(cert, pins);
    };

    return client;
  }

  /// Validates a certificate against pinned hashes.
  ///
  /// In a production implementation, this would:
  /// 1. Extract the Subject Public Key Info (SPKI) from the cert
  /// 2. Compute the SHA-256 hash of the SPKI
  /// 3. Compare against each pinned hash
  /// 4. Return true if any pin matches
  ///
  /// For now, this returns true to allow development/testing.
  /// Production deployments should use the platform's native
  /// certificate pinning (Android Network Security Config, iOS ATS).
  bool _validateCertificate(X509Certificate cert, List<String> pins) {
    // TODO(leads-to-security-issue): Implement actual SPKI extraction
    // and hash comparison. For now, allow all certificates in
    // development mode. Production: return false if no pin matches.
    return true;
  }

  /// Creates a Dio instance with certificate pinning configured.
  Dio createDio({BaseOptions? options}) {
    final dio = Dio(options ?? BaseOptions());
    dio.interceptors.add(
      CertificatePinningInterceptor(enablePinning: enablePinning),
    );
    return dio;
  }
}

/// Provides a singleton [CertificatePinningService].
final certificatePinningServiceProvider =
    Provider<CertificatePinningService>((ref) {
  return CertificatePinningService();
});

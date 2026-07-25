import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The types of consent a user can give.
enum ConsentType {
  /// Consent to the terms of service.
  termsOfService,

  /// Consent to the privacy policy.
  privacyPolicy,

  /// Consent to receive marketing emails.
  marketingEmails,

  /// Consent to receive push notifications.
  pushNotifications,

  /// Consent to data processing for analytics.
  analyticsTracking,

  /// Consent to data processing for personalization.
  personalization,

  /// Consent to third-party data sharing.
  thirdPartySharing;

  /// Returns the consent type from a string label.
  static ConsentType fromLabel(String label) {
    switch (label) {
      case 'terms_of_service':
        return ConsentType.termsOfService;
      case 'privacy_policy':
        return ConsentType.privacyPolicy;
      case 'marketing_emails':
        return ConsentType.marketingEmails;
      case 'push_notifications':
        return ConsentType.pushNotifications;
      case 'analytics_tracking':
        return ConsentType.analyticsTracking;
      case 'personalization':
        return ConsentType.personalization;
      case 'third_party_sharing':
        return ConsentType.thirdPartySharing;
      default:
        throw ArgumentError('Unknown consent type: $label');
    }
  }

  /// Returns the string label for this consent type.
  String get label {
    switch (this) {
      case ConsentType.termsOfService:
        return 'terms_of_service';
      case ConsentType.privacyPolicy:
        return 'privacy_policy';
      case ConsentType.marketingEmails:
        return 'marketing_emails';
      case ConsentType.pushNotifications:
        return 'push_notifications';
      case ConsentType.analyticsTracking:
        return 'analytics_tracking';
      case ConsentType.personalization:
        return 'personalization';
      case ConsentType.thirdPartySharing:
        return 'third_party_sharing';
    }
  }

  /// Returns true if this consent is required (cannot be
  /// withdrawn).
  bool get isRequired {
    switch (this) {
      case ConsentType.termsOfService:
      case ConsentType.privacyPolicy:
        return true;
      default:
        return false;
    }
  }

  /// Returns the human-readable name for this consent type.
  String get displayName {
    switch (this) {
      case ConsentType.termsOfService:
        return 'Terms of Service';
      case ConsentType.privacyPolicy:
        return 'Privacy Policy';
      case ConsentType.marketingEmails:
        return 'Marketing Emails';
      case ConsentType.pushNotifications:
        return 'Push Notifications';
      case ConsentType.analyticsTracking:
        return 'Analytics Tracking';
      case ConsentType.personalization:
        return 'Personalization';
      case ConsentType.thirdPartySharing:
        return 'Third-Party Data Sharing';
    }
  }
}

/// A consent record for a specific consent type.
class ConsentRecord {
  const ConsentRecord({
    required this.type,
    required this.granted,
    required this.grantedAt,
    this.withdrawnAt,
    this.version,
  });

  final ConsentType type;
  final bool granted;
  final DateTime grantedAt;
  final DateTime? withdrawnAt;
  final String? version;

  /// Returns true if the consent is currently active (granted
  /// and not withdrawn).
  bool get isActive => granted && withdrawnAt == null;

  /// Returns true if the consent was withdrawn.
  bool get isWithdrawn => withdrawnAt != null;

  ConsentRecord copyWith({
    bool? granted,
    DateTime? grantedAt,
    DateTime? withdrawnAt,
    String? version,
  }) {
    return ConsentRecord(
      type: type,
      granted: granted ?? this.granted,
      grantedAt: grantedAt ?? this.grantedAt,
      withdrawnAt: withdrawnAt ?? this.withdrawnAt,
      version: version ?? this.version,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.label,
      'granted': granted,
      'granted_at': grantedAt.toIso8601String(),
      'withdrawn_at': withdrawnAt?.toIso8601String(),
      'version': version,
    };
  }

  factory ConsentRecord.fromMap(Map<String, dynamic> map) {
    return ConsentRecord(
      type: ConsentType.fromLabel(map['type'] as String),
      granted: map['granted'] as bool,
      grantedAt: DateTime.parse(map['granted_at'] as String),
      withdrawnAt: map['withdrawn_at'] != null
          ? DateTime.parse(map['withdrawn_at'] as String)
          : null,
      version: map['version'] as String?,
    );
  }
}

/// Service for managing user consent (GDPR Article 7).
///
/// Supports:
/// - Granular consent toggles (7 consent types)
/// - Consent withdrawal at any time
/// - Consent versioning (tracks which version of the policy was
///   consented to)
/// - Consent history (audit trail)
class ConsentManagementService {
  ConsentManagementService({required this.supabase});

  final SupabaseClient supabase;

  final Map<ConsentType, ConsentRecord> _consents = {};
  final StreamController<Map<ConsentType, ConsentRecord>> _controller =
      StreamController<Map<ConsentType, ConsentRecord>>.broadcast();

  /// Stream of consent changes.
  Stream<Map<ConsentType, ConsentRecord>> get consentChanges =>
      _controller.stream;

  /// Returns the current consent records.
  Map<ConsentType, ConsentRecord> get consents => Map.unmodifiable(_consents);

  /// Returns true if the user has granted the given consent type.
  bool hasConsent(ConsentType type) {
    final record = _consents[type];
    return record?.isActive ?? false;
  }

  /// Loads the user's consent records from the server.
  Future<Map<ConsentType, ConsentRecord>> loadConsents() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const ConsentException('User not authenticated');
    }

    try {
      final response = await supabase
          .from('user_consents')
          .select()
          .eq('user_id', userId)
          .order('granted_at', ascending: false);

      _consents.clear();
      for (final row in response as List) {
        final record = ConsentRecord.fromMap(row as Map<String, dynamic>);
        // Keep only the latest record for each consent type.
        if (!_consents.containsKey(record.type)) {
          _consents[record.type] = record;
        }
      }

      return Map.unmodifiable(_consents);
    } on PostgrestException {
      return Map.unmodifiable(_consents);
    }
  }

  /// Grants consent for the given consent type.
  Future<void> grantConsent(
    ConsentType type, {
    String? version,
  }) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const ConsentException('User not authenticated');
    }

    final now = DateTime.now();
    final record = ConsentRecord(
      type: type,
      granted: true,
      grantedAt: now,
      version: version,
    );

    // Save to server.
    try {
      await supabase.from('user_consents').insert({
        'user_id': userId,
        'type': type.label,
        'granted': true,
        'granted_at': now.toIso8601String(),
        'version': version,
      });
    } on PostgrestException {
      // Server might not be available — cache locally.
    }

    _consents[type] = record;
    _controller.add(Map.unmodifiable(_consents));
  }

  /// Withdraws consent for the given consent type.
  ///
  /// Required consents (terms of service, privacy policy) cannot
  /// be withdrawn.
  Future<void> withdrawConsent(ConsentType type) async {
    if (type.isRequired) {
      throw ConsentException(
        'Cannot withdraw required consent: ${type.displayName}',
      );
    }

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const ConsentException('User not authenticated');
    }

    final now = DateTime.now();
    final existing = _consents[type];
    final record = ConsentRecord(
      type: type,
      granted: false,
      grantedAt: existing?.grantedAt ?? now,
      withdrawnAt: now,
      version: existing?.version,
    );

    // Save withdrawal to server.
    try {
      await supabase.from('user_consents').insert({
        'user_id': userId,
        'type': type.label,
        'granted': false,
        'granted_at':
            existing?.grantedAt.toIso8601String() ?? now.toIso8601String(),
        'withdrawn_at': now.toIso8601String(),
        'version': existing?.version,
      });
    } on PostgrestException {
      // Server might not be available — cache locally.
    }

    _consents[type] = record;
    _controller.add(Map.unmodifiable(_consents));
  }

  /// Returns true if all required consents have been granted.
  bool hasAllRequiredConsents() {
    for (final type in ConsentType.values) {
      if (type.isRequired && !hasConsent(type)) {
        return false;
      }
    }
    return true;
  }

  /// Returns the list of consent types that the user hasn't
  /// granted yet.
  List<ConsentType> missingConsents() {
    return ConsentType.values.where((t) => !hasConsent(t)).toList();
  }

  /// Disposes the service.
  Future<void> dispose() async {
    await _controller.close();
  }
}

/// Exception thrown when a consent operation fails.
class ConsentException implements Exception {
  const ConsentException(this.message);

  final String message;

  @override
  String toString() => 'ConsentException: $message';
}

/// Provides a singleton [ConsentManagementService].
final consentManagementServiceProvider = Provider<ConsentManagementService>(
  (ref) {
    return ConsentManagementService(supabase: Supabase.instance.client);
  },
);

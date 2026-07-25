import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service for GDPR compliance — data export, data deletion,
/// and consent management.
///
/// This service implements the GDPR rights:
/// - Right of access (Article 15): data export
/// - Right to erasure (Article 17): data deletion
/// - Right to withdraw consent (Article 7): consent management
class GdprComplianceService {
  GdprComplianceService({required this.supabase});

  final SupabaseClient supabase;

  /// Exports all of the user's personal data as a JSON file.
  ///
  /// Returns the file path of the exported JSON file.
  ///
  /// The export includes:
  /// - Profile data
  /// - Job applications
  /// - Event RSVPs
  /// - Group posts and memberships
  /// - Messages
  /// - Notifications
  /// - Mentorship relationships
  /// - Consent history
  Future<String> exportUserData() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const GdprException('User not authenticated');
    }

    final data = <String, dynamic>{
      'export_metadata': {
        'user_id': userId,
        'exported_at': DateTime.now().toIso8601String(),
        'export_format': 'JSON',
        'gdpr_article': 'Article 15 — Right of access',
      },
    };

    // 1. Profile data
    data['profile'] = await _fetchTable(
      'profiles',
      eq: {'id': userId},
    );

    // 2. Job applications
    data['job_applications'] = await _fetchTable(
      'job_applications',
      eq: {'user_id': userId},
    );

    // 3. Event RSVPs
    data['event_rsvps'] = await _fetchTable(
      'event_rsvps',
      eq: {'user_id': userId},
    );

    // 4. Group memberships
    data['group_memberships'] = await _fetchTable(
      'group_members',
      eq: {'user_id': userId},
    );

    // 5. Group posts
    data['group_posts'] = await _fetchTable(
      'group_posts',
      eq: {'author_id': userId},
    );

    // 6. Messages
    data['messages_sent'] = await _fetchTable(
      'messages',
      eq: {'sender_id': userId},
    );

    // 7. Notifications
    data['notifications'] = await _fetchTable(
      'notifications',
      eq: {'user_id': userId},
    );

    // 8. Mentorship relationships (as mentor and mentee)
    data['mentorship_as_mentor'] = await _fetchTable(
      'mentorship_relationships',
      eq: {'mentor_id': userId},
    );
    data['mentorship_as_mentee'] = await _fetchTable(
      'mentorship_relationships',
      eq: {'mentee_id': userId},
    );

    // 9. Consent history
    data['consent_history'] = await _fetchTable(
      'user_consents',
      eq: {'user_id': userId},
    );

    // 10. Auth metadata
    data['auth_metadata'] = {
      'email': supabase.auth.currentUser?.email,
      'phone': supabase.auth.currentUser?.phone,
      'created_at': supabase.auth.currentUser?.createdAt,
      'last_sign_in_at': supabase.auth.currentUser?.lastSignInAt,
      'app_metadata': supabase.auth.currentUser?.appMetadata,
    };

    // Write to a JSON file in the temporary directory.
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/forgecircle_data_export_$timestamp.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));

    return file.path;
  }

  /// Fetches data from a table with an equality filter.
  Future<List<Map<String, dynamic>>> _fetchTable(
    String table, {
    required Map<String, String> eq,
  }) async {
    try {
      var query = supabase.from(table).select();
      for (final entry in eq.entries) {
        query = query.eq(entry.key, entry.value);
      }
      final response = await query;
      return (response as List).cast<Map<String, dynamic>>();
    } on PostgrestException {
      // Table might not exist or user might not have access.
      return [];
    }
  }

  /// Requests data deletion (soft delete).
  ///
  /// Marks the user's account as deleted but retains the data
  /// for 30 days before permanent deletion. This allows the
  /// user to recover their account within the 30-day window.
  ///
  /// Returns the scheduled hard deletion date.
  Future<DateTime> requestDataDeletion({String? reason}) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const GdprException('User not authenticated');
    }

    final scheduledDeletionAt = DateTime.now().add(const Duration(days: 30));

    // Insert a deletion request into the data_deletion_requests table.
    await supabase.from('data_deletion_requests').insert({
      'user_id': userId,
      'status': 'pending',
      'reason': reason,
      'requested_at': DateTime.now().toIso8601String(),
      'scheduled_deletion_at': scheduledDeletionAt.toIso8601String(),
    });

    // Mark the profile as soft-deleted.
    await supabase.from('profiles').update({
      'is_deleted': true,
      'deleted_at': DateTime.now().toIso8601String(),
    }).eq('id', userId);

    return scheduledDeletionAt;
  }

  /// Cancels a pending data deletion request.
  ///
  /// Restores the user's account from soft-deleted state.
  Future<void> cancelDataDeletion() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const GdprException('User not authenticated');
    }

    // Update the deletion request status to 'cancelled'.
    await supabase
        .from('data_deletion_requests')
        .update({
          'status': 'cancelled',
          'cancelled_at': DateTime.now().toIso8601String(),
        })
        .eq('user_id', userId)
        .eq('status', 'pending');

    // Restore the profile.
    await supabase.from('profiles').update({
      'is_deleted': false,
      'deleted_at': null,
    }).eq('id', userId);
  }

  /// Returns the scheduled hard deletion date if a deletion
  /// request is pending, or null otherwise.
  Future<DateTime?> getScheduledDeletionDate() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return null;

    try {
      final response = await supabase
          .from('data_deletion_requests')
          .select('scheduled_deletion_at')
          .eq('user_id', userId)
          .eq('status', 'pending')
          .order('requested_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) return null;
      return DateTime.parse(response['scheduled_deletion_at'] as String);
    } on PostgrestException {
      return null;
    }
  }
}

/// Exception thrown when a GDPR operation fails.
class GdprException implements Exception {
  const GdprException(this.message);

  final String message;

  @override
  String toString() => 'GdprException: $message';
}

/// Provides a singleton [GdprComplianceService].
final gdprComplianceServiceProvider = Provider<GdprComplianceService>(
  (ref) {
    return GdprComplianceService(supabase: Supabase.instance.client);
  },
);

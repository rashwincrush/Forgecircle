import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The type of content being reported.
enum ReportableContentType {
  user,
  groupPost,
  message,
  event,
  job,
  group;

  static ReportableContentType fromLabel(String label) {
    switch (label) {
      case 'user':
        return ReportableContentType.user;
      case 'group_post':
        return ReportableContentType.groupPost;
      case 'message':
        return ReportableContentType.message;
      case 'event':
        return ReportableContentType.event;
      case 'job':
        return ReportableContentType.job;
      case 'group':
        return ReportableContentType.group;
      default:
        throw ArgumentError('Unknown content type: $label');
    }
  }

  String get label {
    switch (this) {
      case ReportableContentType.user:
        return 'user';
      case ReportableContentType.groupPost:
        return 'group_post';
      case ReportableContentType.message:
        return 'message';
      case ReportableContentType.event:
        return 'event';
      case ReportableContentType.job:
        return 'job';
      case ReportableContentType.group:
        return 'group';
    }
  }
}

/// The reason for reporting content.
enum ReportReason {
  spam,
  harassment,
  hateSpeech,
  violence,
  selfHarm,
  sexualContent,
  misinformation,
  illegalContent,
  other;

  static ReportReason fromLabel(String label) {
    switch (label) {
      case 'spam':
        return ReportReason.spam;
      case 'harassment':
        return ReportReason.harassment;
      case 'hate_speech':
        return ReportReason.hateSpeech;
      case 'violence':
        return ReportReason.violence;
      case 'self_harm':
        return ReportReason.selfHarm;
      case 'sexual_content':
        return ReportReason.sexualContent;
      case 'misinformation':
        return ReportReason.misinformation;
      case 'illegal_content':
        return ReportReason.illegalContent;
      default:
        return ReportReason.other;
    }
  }

  String get label {
    switch (this) {
      case ReportReason.spam:
        return 'spam';
      case ReportReason.harassment:
        return 'harassment';
      case ReportReason.hateSpeech:
        return 'hate_speech';
      case ReportReason.violence:
        return 'violence';
      case ReportReason.selfHarm:
        return 'self_harm';
      case ReportReason.sexualContent:
        return 'sexual_content';
      case ReportReason.misinformation:
        return 'misinformation';
      case ReportReason.illegalContent:
        return 'illegal_content';
      case ReportReason.other:
        return 'other';
    }
  }

  String get displayName {
    switch (this) {
      case ReportReason.spam:
        return 'Spam';
      case ReportReason.harassment:
        return 'Harassment or Bullying';
      case ReportReason.hateSpeech:
        return 'Hate Speech';
      case ReportReason.violence:
        return 'Violence or Threats';
      case ReportReason.selfHarm:
        return 'Self-Harm';
      case ReportReason.sexualContent:
        return 'Sexual Content';
      case ReportReason.misinformation:
        return 'Misinformation';
      case ReportReason.illegalContent:
        return 'Illegal Content';
      case ReportReason.other:
        return 'Other';
    }
  }
}

/// The status of a report.
enum ReportStatus {
  pending,
  underReview,
  actionTaken,
  dismissed,
  escalated;

  static ReportStatus fromLabel(String label) {
    switch (label) {
      case 'pending':
        return ReportStatus.pending;
      case 'under_review':
        return ReportStatus.underReview;
      case 'action_taken':
        return ReportStatus.actionTaken;
      case 'dismissed':
        return ReportStatus.dismissed;
      case 'escalated':
        return ReportStatus.escalated;
      default:
        return ReportStatus.pending;
    }
  }

  String get label {
    switch (this) {
      case ReportStatus.pending:
        return 'pending';
      case ReportStatus.underReview:
        return 'under_review';
      case ReportStatus.actionTaken:
        return 'action_taken';
      case ReportStatus.dismissed:
        return 'dismissed';
      case ReportStatus.escalated:
        return 'escalated';
    }
  }
}

/// A content report submitted by a user.
class ContentReport {
  const ContentReport({
    required this.id,
    required this.reporterId,
    required this.contentType,
    required this.contentId,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.description,
    this.reviewedAt,
    this.reviewedBy,
    this.actionTaken,
  });

  final String id;
  final String reporterId;
  final ReportableContentType contentType;
  final String contentId;
  final ReportReason reason;
  final ReportStatus status;
  final DateTime createdAt;
  final String? description;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? actionTaken;

  factory ContentReport.fromMap(Map<String, dynamic> map) {
    return ContentReport(
      id: map['id'] as String,
      reporterId: map['reporter_id'] as String,
      contentType: ReportableContentType.fromLabel(
        map['content_type'] as String,
      ),
      contentId: map['content_id'] as String,
      reason: ReportReason.fromLabel(map['reason'] as String),
      status: ReportStatus.fromLabel(map['status'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      description: map['description'] as String?,
      reviewedAt: map['reviewed_at'] != null
          ? DateTime.parse(map['reviewed_at'] as String)
          : null,
      reviewedBy: map['reviewed_by'] as String?,
      actionTaken: map['action_taken'] as String?,
    );
  }
}

/// A blocked user relationship.
class BlockedUser {
  const BlockedUser({
    required this.id,
    required this.blockerId,
    required this.blockedId,
    required this.blockedAt,
  });

  final String id;
  final String blockerId;
  final String blockedId;
  final DateTime blockedAt;

  factory BlockedUser.fromMap(Map<String, dynamic> map) {
    return BlockedUser(
      id: map['id'] as String,
      blockerId: map['blocker_id'] as String,
      blockedId: map['blocked_id'] as String,
      blockedAt: DateTime.parse(map['blocked_at'] as String),
    );
  }
}

/// Service for content moderation — reporting, blocking, and
/// admin queue management.
///
/// Supports:
/// - Reporting users, posts, messages, events, jobs, and groups
/// - Blocking users (prevents all interaction)
/// - Viewing blocked users list
/// - Unblocking users
class ContentModerationService {
  ContentModerationService({required this.supabase});

  final SupabaseClient supabase;

  /// Reports a piece of content.
  ///
  /// [contentType] — the type of content being reported.
  /// [contentId] — the ID of the content.
  /// [reason] — the reason for reporting.
  /// [description] — optional additional details.
  Future<ContentReport> reportContent({
    required ReportableContentType contentType,
    required String contentId,
    required ReportReason reason,
    String? description,
  }) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const ModerationException('User not authenticated');
    }

    final response = await supabase
        .from('content_reports')
        .insert({
          'reporter_id': userId,
          'content_type': contentType.label,
          'content_id': contentId,
          'reason': reason.label,
          'description': description,
          'status': ReportStatus.pending.label,
          'created_at': DateTime.now().toIso8601String(),
        })
        .select()
        .single();

    return ContentReport.fromMap(response);
  }

  /// Blocks a user, preventing all interaction.
  Future<BlockedUser> blockUser(String blockedUserId) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const ModerationException('User not authenticated');
    }

    final response = await supabase
        .from('blocked_users')
        .insert({
          'blocker_id': userId,
          'blocked_id': blockedUserId,
          'blocked_at': DateTime.now().toIso8601String(),
        })
        .select()
        .single();

    return BlockedUser.fromMap(response);
  }

  /// Unblocks a previously blocked user.
  Future<void> unblockUser(String blockedUserId) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const ModerationException('User not authenticated');
    }

    await supabase
        .from('blocked_users')
        .delete()
        .eq('blocker_id', userId)
        .eq('blocked_id', blockedUserId);
  }

  /// Returns the list of users blocked by the current user.
  Future<List<BlockedUser>> getBlockedUsers() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const ModerationException('User not authenticated');
    }

    try {
      final response = await supabase
          .from('blocked_users')
          .select()
          .eq('blocker_id', userId)
          .order('blocked_at', ascending: false);

      return (response as List)
          .map((e) => BlockedUser.fromMap(e as Map<String, dynamic>))
          .toList();
    } on PostgrestException {
      return [];
    }
  }

  /// Returns true if the current user has blocked the given user.
  Future<bool> isUserBlocked(String blockedUserId) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return false;

    try {
      final response = await supabase
          .from('blocked_users')
          .select('id')
          .eq('blocker_id', userId)
          .eq('blocked_id', blockedUserId)
          .maybeSingle();

      return response != null;
    } on PostgrestException {
      return false;
    }
  }

  /// Returns the reports submitted by the current user.
  Future<List<ContentReport>> getMyReports() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const ModerationException('User not authenticated');
    }

    try {
      final response = await supabase
          .from('content_reports')
          .select()
          .eq('reporter_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((e) => ContentReport.fromMap(e as Map<String, dynamic>))
          .toList();
    } on PostgrestException {
      return [];
    }
  }
}

/// Exception thrown when a moderation operation fails.
class ModerationException implements Exception {
  const ModerationException(this.message);

  final String message;

  @override
  String toString() => 'ModerationException: $message';
}

/// Provides a singleton [ContentModerationService].
final contentModerationServiceProvider = Provider<ContentModerationService>(
  (ref) {
    return ContentModerationService(supabase: Supabase.instance.client);
  },
);

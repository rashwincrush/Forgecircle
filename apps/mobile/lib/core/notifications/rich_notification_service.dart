import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'push_notification_service.dart';

/// Service for building rich notification details with images,
/// action buttons, and platform-specific styling.
///
/// This service extends the basic PushNotificationService by
/// providing rich notification features:
/// - Android: BigPictureStyle, BigTextStyle, action buttons,
///   progress bars, categories
/// - iOS: attachments, category identifiers, thread identifiers
class RichNotificationService {
  RichNotificationService();

  /// Returns the Android notification details for a rich
  /// notification with BigPictureStyle and action buttons.
  ///
  /// `imageFilePath` — local file path of the image to display.
  /// `type` — notification type, used to determine action buttons.
  /// [channelId] — Android notification channel ID.
  AndroidNotificationDetails androidDetails({
    required NotificationType type,
    required String channelId,
    String? imageFilePath,
    String? bigText,
    bool isProgress = false,
    int? progress,
    int? maxProgress,
  }) {
    // Build style information.
    StyleInformation styleInformation;
    if (imageFilePath != null) {
      styleInformation = BigPictureStyleInformation(
        FilePathAndroidBitmap(imageFilePath),
        largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
        contentTitle: type.name,
        summaryText: '<b>ForgeCircle</b>',
        htmlFormatContentTitle: true,
        htmlFormatSummaryText: true,
      );
    } else if (bigText != null) {
      styleInformation = BigTextStyleInformation(
        bigText,
        contentTitle: type.name,
        summaryText: 'ForgeCircle',
      );
    } else {
      styleInformation = const DefaultStyleInformation(false, false);
    }

    // Build action buttons based on notification type.
    final actions = _actionsForType(type);

    return AndroidNotificationDetails(
      channelId,
      NotificationChannels.channelName(channelId),
      channelDescription: NotificationChannels.channelDescription(channelId),
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: styleInformation,
      actions: actions,
      category: _androidCategoryForType(type),
      visibility: NotificationVisibility.public,
      showProgress: isProgress,
      progress: progress ?? 0,
      maxProgress: maxProgress ?? 100,
      groupKey: _groupKeyForType(type),
      icon: '@mipmap/ic_notification',
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
    );
  }

  /// Returns the iOS notification details for a rich notification
  /// with category identifier and thread identifier.
  DarwinNotificationDetails iosDetails({
    required NotificationType type,
    String? threadId,
  }) {
    return DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      categoryIdentifier: _iosCategoryForType(type),
      threadIdentifier: threadId ?? 'forgecircle_${type.name}',
      interruptionLevel: _interruptionLevelForType(type),
    );
  }

  /// Returns the action buttons for a given notification type.
  ///
  /// Action buttons allow the user to take quick actions directly
  /// from the notification without opening the app.
  List<AndroidNotificationAction> _actionsForType(NotificationType type) {
    switch (type) {
      case NotificationType.message:
      case NotificationType.groupMention:
        return [
          const AndroidNotificationAction(
            'reply_action',
            'Reply',
            inputs: [
              AndroidNotificationActionInput(
                label: 'Type your reply',
              ),
            ],
            showsUserInterface: true,
          ),
          const AndroidNotificationAction(
            'mark_read_action',
            'Mark as Read',
          ),
        ];
      case NotificationType.jobApplication:
        return [
          const AndroidNotificationAction(
            'view_application_action',
            'View Application',
            showsUserInterface: true,
          ),
        ];
      case NotificationType.jobPosted:
        return [
          const AndroidNotificationAction(
            'view_job_action',
            'View Job',
            showsUserInterface: true,
          ),
          const AndroidNotificationAction(
            'save_job_action',
            'Save Job',
            cancelNotification: false,
          ),
        ];
      case NotificationType.eventReminder:
      case NotificationType.eventStarting:
        return [
          const AndroidNotificationAction(
            'view_event_action',
            'View Event',
            showsUserInterface: true,
          ),
          const AndroidNotificationAction(
            'add_to_calendar_action',
            'Add to Calendar',
            cancelNotification: false,
          ),
        ];
      case NotificationType.groupPost:
        return [
          const AndroidNotificationAction(
            'view_post_action',
            'View Post',
            showsUserInterface: true,
          ),
          const AndroidNotificationAction(
            'like_post_action',
            'Like',
            cancelNotification: false,
          ),
        ];
      case NotificationType.adminAnnouncement:
        return [
          const AndroidNotificationAction(
            'view_announcement_action',
            'View',
            showsUserInterface: true,
          ),
        ];
      case NotificationType.mentorshipRequest:
        return [
          const AndroidNotificationAction(
            'accept_request_action',
            'Accept',
            showsUserInterface: true,
          ),
          const AndroidNotificationAction(
            'decline_request_action',
            'Decline',
            showsUserInterface: true,
          ),
        ];
      case NotificationType.mentorshipAccepted:
        return [
          const AndroidNotificationAction(
            'view_mentorship_action',
            'View Mentorship',
            showsUserInterface: true,
          ),
        ];
    }
  }

  /// Returns the Android notification category for a type.
  AndroidNotificationCategory? _androidCategoryForType(NotificationType type) {
    switch (type) {
      case NotificationType.message:
      case NotificationType.groupMention:
      case NotificationType.groupPost:
        return AndroidNotificationCategory.message;
      case NotificationType.jobApplication:
      case NotificationType.jobPosted:
        return AndroidNotificationCategory.recommendation;
      case NotificationType.eventReminder:
      case NotificationType.eventStarting:
        return AndroidNotificationCategory.reminder;
      case NotificationType.adminAnnouncement:
        return AndroidNotificationCategory.recommendation;
      default:
        return null;
    }
  }

  /// Returns the iOS category identifier for a type.
  String _iosCategoryForType(NotificationType type) {
    switch (type) {
      case NotificationType.message:
        return 'MESSAGE_CATEGORY';
      case NotificationType.jobApplication:
        return 'JOB_APPLICATION_CATEGORY';
      case NotificationType.jobPosted:
        return 'JOB_POSTED_CATEGORY';
      case NotificationType.eventReminder:
        return 'EVENT_REMINDER_CATEGORY';
      case NotificationType.eventStarting:
        return 'EVENT_STARTING_CATEGORY';
      case NotificationType.groupPost:
        return 'GROUP_POST_CATEGORY';
      case NotificationType.groupMention:
        return 'GROUP_MENTION_CATEGORY';
      case NotificationType.adminAnnouncement:
        return 'ADMIN_ANNOUNCEMENT_CATEGORY';
      case NotificationType.mentorshipRequest:
        return 'MENTORSHIP_REQUEST_CATEGORY';
      case NotificationType.mentorshipAccepted:
        return 'MENTORSHIP_ACCEPTED_CATEGORY';
    }
  }

  /// Returns the group key for grouping notifications of the same
  /// type.
  String _groupKeyForType(NotificationType type) {
    return 'forgecircle_${type.name}';
  }

  /// Returns the iOS interruption level for a notification type.
  ///
  /// - timeSensitive: Shown immediately even in Focus mode
  /// - active: Shown immediately when device is active
  /// - passive: Shown when the user is not actively using the
  ///   device
  InterruptionLevel _interruptionLevelForType(NotificationType type) {
    switch (type) {
      case NotificationType.message:
      case NotificationType.groupMention:
        return InterruptionLevel.timeSensitive;
      case NotificationType.eventStarting:
        return InterruptionLevel.timeSensitive;
      case NotificationType.adminAnnouncement:
        return InterruptionLevel.active;
      default:
        return InterruptionLevel.active;
    }
  }

  /// Downloads an image from [url] and returns the local file
  /// path.
  ///
  /// This is used for Android BigPictureStyle which requires a
  /// local file path. On iOS, the Notification Service Extension
  /// handles image downloading.
  Future<String?> downloadImage(String url) async {
    // In a production app, this would download the image to a
    // temporary directory and return the file path.
    // For now, we return null and fall back to a text notification.
    // The actual implementation would use http.get() and save to
    // path_provider's temporary directory.
    return null;
  }
}

/// Provides a singleton [RichNotificationService].
final richNotificationServiceProvider = Provider<RichNotificationService>(
  (ref) {
    return RichNotificationService();
  },
);

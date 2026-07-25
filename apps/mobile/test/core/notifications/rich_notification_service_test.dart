import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/notifications/push_notification_service.dart';
import 'package:forgecircle_mobile/core/notifications/rich_notification_service.dart';

void main() {
  late RichNotificationService service;

  setUp(() {
    service = RichNotificationService();
  });

  group('RichNotificationService.androidDetails', () {
    test('returns details with BigPictureStyle when image provided', () {
      final details = service.androidDetails(
        type: NotificationType.message,
        channelId: NotificationChannels.messages,
        imageFilePath: '/tmp/test.jpg',
      );

      expect(details.styleInformation, isA<BigPictureStyleInformation>());
    });

    test('returns details with BigTextStyle when bigText provided', () {
      final details = service.androidDetails(
        type: NotificationType.message,
        channelId: NotificationChannels.messages,
        bigText: 'This is a long message body that needs BigTextStyle',
      );

      expect(details.styleInformation, isA<BigTextStyleInformation>());
    });

    test('returns details with DefaultStyle when no image or bigText', () {
      final details = service.androidDetails(
        type: NotificationType.adminAnnouncement,
        channelId: NotificationChannels.admin,
      );

      expect(details.styleInformation, isA<DefaultStyleInformation>());
    });

    test('message type has reply and mark read actions', () {
      final details = service.androidDetails(
        type: NotificationType.message,
        channelId: NotificationChannels.messages,
      );

      expect(details.actions, isNotNull);
      expect(details.actions!.length, 2);
      expect(details.actions![0].id, 'reply_action');
      expect(details.actions![1].id, 'mark_read_action');
    });

    test('job posted type has view and save actions', () {
      final details = service.androidDetails(
        type: NotificationType.jobPosted,
        channelId: NotificationChannels.jobs,
      );

      expect(details.actions!.length, 2);
      expect(details.actions![0].id, 'view_job_action');
      expect(details.actions![1].id, 'save_job_action');
    });

    test('event reminder has view and add to calendar actions', () {
      final details = service.androidDetails(
        type: NotificationType.eventReminder,
        channelId: NotificationChannels.events,
      );

      expect(details.actions!.length, 2);
      expect(details.actions![0].id, 'view_event_action');
      expect(details.actions![1].id, 'add_to_calendar_action');
    });

    test('mentorship request has accept and decline actions', () {
      final details = service.androidDetails(
        type: NotificationType.mentorshipRequest,
        channelId: NotificationChannels.defaultChannel,
      );

      expect(details.actions!.length, 2);
      expect(details.actions![0].id, 'accept_request_action');
      expect(details.actions![1].id, 'decline_request_action');
    });

    test('group post has view and like actions', () {
      final details = service.androidDetails(
        type: NotificationType.groupPost,
        channelId: NotificationChannels.messages,
      );

      expect(details.actions!.length, 2);
      expect(details.actions![0].id, 'view_post_action');
      expect(details.actions![1].id, 'like_post_action');
    });

    test('visibility is public', () {
      final details = service.androidDetails(
        type: NotificationType.message,
        channelId: NotificationChannels.messages,
      );

      expect(details.visibility, NotificationVisibility.public);
    });

    test('autoCancel is true', () {
      final details = service.androidDetails(
        type: NotificationType.message,
        channelId: NotificationChannels.messages,
      );

      expect(details.autoCancel, isTrue);
    });
  });

  group('RichNotificationService.iosDetails', () {
    test('returns details with category identifier', () {
      final details = service.iosDetails(
        type: NotificationType.message,
      );

      expect(details.categoryIdentifier, 'MESSAGE_CATEGORY');
    });

    test('returns details with thread identifier', () {
      final details = service.iosDetails(
        type: NotificationType.jobPosted,
        threadId: 'job_123',
      );

      expect(details.threadIdentifier, 'job_123');
    });

    test('returns details with default thread identifier', () {
      final details = service.iosDetails(
        type: NotificationType.eventReminder,
      );

      expect(details.threadIdentifier, 'forgecircle_eventReminder');
    });

    test('message type has timeSensitive interruption level', () {
      final details = service.iosDetails(
        type: NotificationType.message,
      );

      expect(details.interruptionLevel, InterruptionLevel.timeSensitive);
    });

    test('event starting has timeSensitive interruption level', () {
      final details = service.iosDetails(
        type: NotificationType.eventStarting,
      );

      expect(details.interruptionLevel, InterruptionLevel.timeSensitive);
    });

    test('admin announcement has active interruption level', () {
      final details = service.iosDetails(
        type: NotificationType.adminAnnouncement,
      );

      expect(details.interruptionLevel, InterruptionLevel.active);
    });

    test('all notification types have iOS categories', () {
      for (final type in NotificationType.values) {
        final details = service.iosDetails(type: type);
        expect(details.categoryIdentifier, isNotEmpty);
      }
    });
  });

  group('RichNotificationService.downloadImage', () {
    test('returns null for placeholder implementation', () async {
      final result = await service.downloadImage('https://example.com/img.jpg');
      // The placeholder implementation returns null.
      expect(result, isNull);
    });
  });
}

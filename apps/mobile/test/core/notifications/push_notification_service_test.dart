import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/notifications/push_notification_service.dart';

void main() {
  group('NotificationType', () {
    test('fromLabel maps all 10 types correctly', () {
      expect(
        NotificationType.fromLabel('message'),
        NotificationType.message,
      );
      expect(
        NotificationType.fromLabel('job_application'),
        NotificationType.jobApplication,
      );
      expect(
        NotificationType.fromLabel('job_posted'),
        NotificationType.jobPosted,
      );
      expect(
        NotificationType.fromLabel('event_reminder'),
        NotificationType.eventReminder,
      );
      expect(
        NotificationType.fromLabel('event_starting'),
        NotificationType.eventStarting,
      );
      expect(
        NotificationType.fromLabel('group_post'),
        NotificationType.groupPost,
      );
      expect(
        NotificationType.fromLabel('group_mention'),
        NotificationType.groupMention,
      );
      expect(
        NotificationType.fromLabel('admin_announcement'),
        NotificationType.adminAnnouncement,
      );
      expect(
        NotificationType.fromLabel('mentorship_request'),
        NotificationType.mentorshipRequest,
      );
      expect(
        NotificationType.fromLabel('mentorship_accepted'),
        NotificationType.mentorshipAccepted,
      );
    });

    test('fromLabel defaults to adminAnnouncement for unknown', () {
      expect(
        NotificationType.fromLabel('unknown'),
        NotificationType.adminAnnouncement,
      );
      expect(
        NotificationType.fromLabel(null),
        NotificationType.adminAnnouncement,
      );
    });

    test('channelId maps to correct Android channel', () {
      expect(
        NotificationType.message.channelId,
        NotificationChannels.messages,
      );
      expect(
        NotificationType.groupMention.channelId,
        NotificationChannels.messages,
      );
      expect(
        NotificationType.jobApplication.channelId,
        NotificationChannels.jobs,
      );
      expect(
        NotificationType.jobPosted.channelId,
        NotificationChannels.jobs,
      );
      expect(
        NotificationType.eventReminder.channelId,
        NotificationChannels.events,
      );
      expect(
        NotificationType.eventStarting.channelId,
        NotificationChannels.events,
      );
      expect(
        NotificationType.adminAnnouncement.channelId,
        NotificationChannels.admin,
      );
      expect(
        NotificationType.mentorshipRequest.channelId,
        NotificationChannels.defaultChannel,
      );
    });

    test('deepLink returns correct route with data', () {
      expect(
        NotificationType.message.deepLink({'conversation_id': 'c1'}),
        '/messages/c1',
      );
      expect(
        NotificationType.message.deepLink({}),
        '/messages',
      );
      expect(
        NotificationType.jobPosted.deepLink({'job_id': 'j1'}),
        '/jobs/j1',
      );
      expect(
        NotificationType.eventReminder.deepLink({'event_id': 'e1'}),
        '/events/e1',
      );
      expect(
        NotificationType.groupPost.deepLink({'group_id': 'g1'}),
        '/groups/g1',
      );
      expect(
        NotificationType.adminAnnouncement.deepLink({}),
        '/dashboard',
      );
      expect(
        NotificationType.mentorshipRequest.deepLink({}),
        '/profile',
      );
    });
  });

  group('NotificationChannels', () {
    test('all contains 5 channels', () {
      expect(NotificationChannels.all.length, 5);
      expect(
        NotificationChannels.all,
        contains(NotificationChannels.defaultChannel),
      );
      expect(NotificationChannels.all, contains(NotificationChannels.messages));
      expect(NotificationChannels.all, contains(NotificationChannels.jobs));
      expect(NotificationChannels.all, contains(NotificationChannels.events));
      expect(NotificationChannels.all, contains(NotificationChannels.admin));
    });

    test('channelName returns human-readable name', () {
      expect(
        NotificationChannels.channelName(NotificationChannels.messages),
        'Messages',
      );
      expect(
        NotificationChannels.channelName(NotificationChannels.jobs),
        'Jobs',
      );
      expect(
        NotificationChannels.channelName(NotificationChannels.events),
        'Events',
      );
      expect(
        NotificationChannels.channelName(NotificationChannels.admin),
        'Admin Announcements',
      );
      expect(
        NotificationChannels.channelName(NotificationChannels.defaultChannel),
        'Default',
      );
    });

    test('channelDescription returns description', () {
      expect(
        NotificationChannels.channelDescription(NotificationChannels.messages),
        'Direct messages and group mentions',
      );
      expect(
        NotificationChannels.channelDescription(NotificationChannels.jobs),
        'Job application updates and new job postings',
      );
      expect(
        NotificationChannels.channelDescription(NotificationChannels.events),
        'Event reminders and start notifications',
      );
      expect(
        NotificationChannels.channelDescription(NotificationChannels.admin),
        'Administrative announcements',
      );
      expect(
        NotificationChannels.channelDescription(
          NotificationChannels.defaultChannel,
        ),
        'General notifications',
      );
    });
  });

  group('PushNotification', () {
    test('can be constructed with all fields', () {
      const notification = PushNotification(
        id: 'n1',
        type: NotificationType.message,
        title: 'New Message',
        body: 'Hello world',
        data: {'conversation_id': 'c1'},
        imageUrl: 'https://example.com/image.jpg',
        deepLink: '/messages/c1',
      );

      expect(notification.id, 'n1');
      expect(notification.type, NotificationType.message);
      expect(notification.title, 'New Message');
      expect(notification.body, 'Hello world');
      expect(notification.data['conversation_id'], 'c1');
      expect(notification.imageUrl, 'https://example.com/image.jpg');
      expect(notification.deepLink, '/messages/c1');
    });

    test('can be constructed with minimal fields', () {
      const notification = PushNotification(
        id: 'n1',
        type: NotificationType.adminAnnouncement,
        title: 'Announcement',
        body: 'Test',
      );

      expect(notification.data, isEmpty);
      expect(notification.imageUrl, isNull);
      expect(notification.deepLink, isNull);
    });
  });
}

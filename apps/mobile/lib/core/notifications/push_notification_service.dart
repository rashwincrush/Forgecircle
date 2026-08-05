// ignore_for_file: unreachable_from_main

import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../network/supabase_provider.dart';

/// The 10 notification types supported by the app.
enum NotificationType {
  message,
  jobApplication,
  jobPosted,
  eventReminder,
  eventStarting,
  groupPost,
  groupMention,
  adminAnnouncement,
  mentorshipRequest,
  mentorshipAccepted;

  /// Returns the notification type from a string label.
  static NotificationType fromLabel(String? label) {
    switch (label) {
      case 'message':
        return NotificationType.message;
      case 'job_application':
        return NotificationType.jobApplication;
      case 'job_posted':
        return NotificationType.jobPosted;
      case 'event_reminder':
        return NotificationType.eventReminder;
      case 'event_starting':
        return NotificationType.eventStarting;
      case 'group_post':
        return NotificationType.groupPost;
      case 'group_mention':
        return NotificationType.groupMention;
      case 'admin_announcement':
        return NotificationType.adminAnnouncement;
      case 'mentorship_request':
        return NotificationType.mentorshipRequest;
      case 'mentorship_accepted':
        return NotificationType.mentorshipAccepted;
      default:
        return NotificationType.adminAnnouncement;
    }
  }

  /// Returns the Android channel ID for this notification type.
  String get channelId {
    switch (this) {
      case NotificationType.message:
      case NotificationType.groupMention:
        return NotificationChannels.messages;
      case NotificationType.jobApplication:
      case NotificationType.jobPosted:
        return NotificationChannels.jobs;
      case NotificationType.eventReminder:
      case NotificationType.eventStarting:
        return NotificationChannels.events;
      case NotificationType.adminAnnouncement:
        return NotificationChannels.admin;
      default:
        return NotificationChannels.defaultChannel;
    }
  }

  /// Returns the deep link route for this notification type.
  String? deepLink(Map<String, dynamic> data) {
    switch (this) {
      case NotificationType.message:
        final conversationId = data['conversation_id'] as String?;
        return conversationId != null
            ? '/messages/$conversationId'
            : '/messages';
      case NotificationType.jobApplication:
      case NotificationType.jobPosted:
        final jobId = data['job_id'] as String?;
        return jobId != null ? '/jobs/$jobId' : '/jobs';
      case NotificationType.eventReminder:
      case NotificationType.eventStarting:
        final eventId = data['event_id'] as String?;
        return eventId != null ? '/events/$eventId' : '/events';
      case NotificationType.groupPost:
      case NotificationType.groupMention:
        final groupId = data['group_id'] as String?;
        return groupId != null ? '/groups/$groupId' : '/groups';
      case NotificationType.adminAnnouncement:
        return '/dashboard';
      case NotificationType.mentorshipRequest:
      case NotificationType.mentorshipAccepted:
        return '/profile';
    }
  }
}

/// Android notification channels.
class NotificationChannels {
  static const String defaultChannel = 'forgecircle_default';
  static const String messages = 'forgecircle_messages';
  static const String jobs = 'forgecircle_jobs';
  static const String events = 'forgecircle_events';
  static const String admin = 'forgecircle_admin';

  static const List<String> all = [
    defaultChannel,
    messages,
    jobs,
    events,
    admin,
  ];

  static String channelName(String id) {
    switch (id) {
      case messages:
        return 'Messages';
      case jobs:
        return 'Jobs';
      case events:
        return 'Events';
      case admin:
        return 'Admin Announcements';
      default:
        return 'Default';
    }
  }

  static String channelDescription(String id) {
    switch (id) {
      case messages:
        return 'Direct messages and group mentions';
      case jobs:
        return 'Job application updates and new job postings';
      case events:
        return 'Event reminders and start notifications';
      case admin:
        return 'Administrative announcements';
      default:
        return 'General notifications';
    }
  }
}

/// A parsed push notification with deep link payload.
class PushNotification {
  const PushNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.data = const {},
    this.imageUrl,
    this.deepLink,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final String? imageUrl;
  final String? deepLink;
}

/// Service for managing push notifications via FCM (Android) and
/// APNs (iOS).
///
/// Responsibilities:
/// - Initialize Firebase Messaging and flutter_local_notifications
/// - Request notification permissions
/// - Set up Android notification channels
/// - Configure APNs for iOS
/// - Handle foreground, background, and terminated notification
///   delivery
/// - Parse notification payloads into [PushNotification] objects
///   with deep links
/// - Persist notifications to the local Drift cache
class PushNotificationService {
  PushNotificationService({required this.db});

  final AppDatabase db;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  String? _fcmToken;
  String? _apnsToken;

  /// Returns true if the service has been initialized.
  bool get isInitialized => _isInitialized;

  /// Returns the current FCM token (Android).
  String? get fcmToken => _fcmToken;

  /// Returns the current APNs token (iOS).
  String? get apnsToken => _apnsToken;

  /// Stream of notifications received while the app is in the
  /// foreground.
  final StreamController<PushNotification> _foregroundController =
      StreamController<PushNotification>.broadcast();

  Stream<PushNotification> get foregroundNotifications =>
      _foregroundController.stream;

  /// Stream of notifications that were tapped by the user.
  final StreamController<PushNotification> _tapController =
      StreamController<PushNotification>.broadcast();

  Stream<PushNotification> get notificationTaps => _tapController.stream;

  /// Initializes the push notification service.
  ///
  /// Must be called once at app startup after Firebase has been
  /// initialized.
  Future<void> initialize() async {
    if (_isInitialized) return;

    // 1. Initialize flutter_local_notifications.
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // 2. Set up Android notification channels.
    if (Platform.isAndroid) {
      await _setupAndroidChannels();
    }

    // 3. Configure Firebase Messaging.
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 4. Request permission (iOS shows a dialog, Android is
    //    granted by default on Android 13+).
    await requestPermissions();

    // 5. Get FCM token.
    _fcmToken = await FirebaseMessaging.instance.getToken();

    // 5a. Register FCM token with backend (push_tokens table).
    if (_fcmToken != null) {
      await _registerTokenWithBackend(_fcmToken!, 'android');
    }
    FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      _fcmToken = token;
      // Re-register on token refresh
      _registerTokenWithBackend(token, 'android');
    });

    // 6. Get APNs token (iOS only).
    if (Platform.isIOS) {
      _apnsToken = await FirebaseMessaging.instance.getAPNSToken();
      if (_apnsToken != null) {
        await _registerTokenWithBackend(_apnsToken!, 'ios');
      }
    }

    // 7. Set up message listeners.
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
    FirebaseMessaging.onBackgroundMessage(_backgroundMessageHandler);

    // 8. Check for initial notification (app opened from terminated).
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageTap(initialMessage);
    }

    _isInitialized = true;
  }

  /// Registers (or updates) the push token in the backend push_tokens table.
  /// Called automatically on app launch and on token refresh.
  Future<void> _registerTokenWithBackend(String token, String platform) async {
    try {
      final client = Supabase.instance.client;
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;

      // Upsert: insert or update if exists (same user_id + token)
      await client.from('push_tokens').upsert({
        'user_id': userId,
        'token': token,
        'platform': platform,
        'is_active': true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,token');
    } catch (e) {
      // Don't block initialization if token registration fails
      print('push_notification_service: Failed to register token: $e');
    }
  }

  /// Requests notification permissions from the user.
  Future<NotificationSettings> requestPermissions() async {
    return FirebaseMessaging.instance.requestPermission();
  }

  /// Sets up the Android notification channels.
  Future<void> _setupAndroidChannels() async {
    for (final channelId in NotificationChannels.all) {
      final channel = AndroidNotificationChannel(
        channelId,
        NotificationChannels.channelName(channelId),
        description: NotificationChannels.channelDescription(channelId),
        importance: Importance.high,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }
  }

  /// Handles a foreground message by showing a local notification
  /// and emitting it on the foreground stream.
  void _handleForegroundMessage(RemoteMessage message) {
    final notification = _parseMessage(message);
    _foregroundController.add(notification);

    // Show a local notification (FCM doesn't show notifications
    // automatically when the app is in the foreground).
    _showLocalNotification(notification);
  }

  /// Handles a notification tap by emitting the notification on
  /// the tap stream (for navigation to the deep link).
  void _handleMessageTap(RemoteMessage message) {
    final notification = _parseMessage(message);
    _tapController.add(notification);
  }

  /// Handles a local notification tap.
  void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;

    final data = _decodePayload(payload);
    final notification = _parseData(data);
    _tapController.add(notification);
  }

  /// Shows a local notification with the given [PushNotification].
  Future<void> _showLocalNotification(PushNotification notification) async {
    final androidDetails = AndroidNotificationDetails(
      notification.type.channelId,
      NotificationChannels.channelName(notification.type.channelId),
      channelDescription:
          NotificationChannels.channelDescription(notification.type.channelId),
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: notification.imageUrl != null
          ? BigPictureStyleInformation(
              FilePathAndroidBitmap(notification.imageUrl!),
            )
          : const DefaultStyleInformation(false, false),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final notificationId = notification.id.hashCode;
    await _localNotifications.show(
      notificationId,
      notification.title,
      notification.body,
      details,
      payload: _encodePayload(notification),
    );

    // Persist to local cache.
    await _persistNotification(notification);
  }

  /// Persists a notification to the local Drift cache.
  Future<void> _persistNotification(PushNotification notification) async {
    await db.into(db.notifications).insert(
          NotificationsCompanion.insert(
            id: notification.id,
            type: Value(notification.type.name),
            title: Value(notification.title),
            body: Value(notification.body),
            linkUrl: Value(notification.deepLink),
            createdAt: Value(DateTime.now()),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  /// Parses a Firebase RemoteMessage into a PushNotification.
  PushNotification _parseMessage(RemoteMessage message) {
    final data = message.data;
    final notification = message.notification;

    return PushNotification(
      id: message.messageId ?? data['id']?.toString() ?? '',
      type: NotificationType.fromLabel(data['type'] as String?),
      title: notification?.title ?? data['title']?.toString() ?? '',
      body: notification?.body ?? data['body']?.toString() ?? '',
      data: data,
      imageUrl:
          notification?.android?.imageUrl ?? data['image_url']?.toString(),
      deepLink:
          NotificationType.fromLabel(data['type'] as String?).deepLink(data),
    );
  }

  /// Parses a data map into a PushNotification.
  PushNotification _parseData(Map<String, dynamic> data) {
    final type = NotificationType.fromLabel(data['type'] as String?);
    return PushNotification(
      id: data['id']?.toString() ?? '',
      type: type,
      title: data['title']?.toString() ?? '',
      body: data['body']?.toString() ?? '',
      data: data,
      imageUrl: data['image_url']?.toString(),
      deepLink: type.deepLink(data),
    );
  }

  String _encodePayload(PushNotification notification) {
    return notification.data.toString();
  }

  Map<String, dynamic> _decodePayload(String payload) {
    // Simple parsing — in production, use jsonDecode.
    try {
      final cleaned =
          payload.replaceAll('{', '').replaceAll('}', '').replaceAll(' ', '');
      final pairs = cleaned.split(',');
      final result = <String, dynamic>{};
      for (final pair in pairs) {
        final kv = pair.split(':');
        if (kv.length == 2) {
          result[kv[0]] = kv[1];
        }
      }
      return result;
    } on Exception {
      return <String, dynamic>{};
    }
  }

  /// Subscribes to a FCM topic.
  Future<void> subscribeToTopic(String topic) async {
    await FirebaseMessaging.instance.subscribeToTopic(topic);
  }

  /// Unsubscribes from a FCM topic.
  Future<void> unsubscribeFromTopic(String topic) async {
    await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
  }

  /// Disposes the service and closes the streams.
  Future<void> dispose() async {
    await _foregroundController.close();
    await _tapController.close();
  }
}

/// Top-level background message handler.
///
/// Must be a top-level function (not a class method or closure)
/// so that it can be referenced in release mode.
@pragma('vm:entry-point')
Future<void> _backgroundMessageHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized in the background isolate.
  await Firebase.initializeApp();
  // Background messages are handled by the system tray — no
  // additional processing needed here.
}

/// Provides a singleton [PushNotificationService].
final pushNotificationServiceProvider = Provider<PushNotificationService>(
  (ref) {
    return PushNotificationService(db: ref.read(databaseProvider));
  },
);

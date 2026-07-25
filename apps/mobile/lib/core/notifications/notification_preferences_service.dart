import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'push_notification_service.dart';

/// User's notification preferences.
///
/// Each notification type can be toggled on/off independently.
/// Quiet hours define a time range during which notifications
/// are silenced (delivered but not shown).
class NotificationPreferences {
  NotificationPreferences({
    Set<NotificationType>? enabledTypes,
    this.quietHoursEnabled = false,
    this.quietHoursStart,
    this.quietHoursEnd,
    this.pushEnabled = true,
    this.emailEnabled = true,
    this.inAppEnabled = true,
  }) : enabledTypes = enabledTypes ?? NotificationType.values.toSet();

  /// Which notification types are enabled.
  final Set<NotificationType> enabledTypes;

  /// Whether quiet hours are enabled.
  final bool quietHoursEnabled;

  /// Start of quiet hours (24-hour format, e.g. "22:00").
  final String? quietHoursStart;

  /// End of quiet hours (24-hour format, e.g. "07:00").
  final String? quietHoursEnd;

  /// Whether push notifications are enabled globally.
  final bool pushEnabled;

  /// Whether email notifications are enabled.
  final bool emailEnabled;

  /// Whether in-app notifications are enabled.
  final bool inAppEnabled;

  /// Returns true if the given notification type is enabled.
  bool isTypeEnabled(NotificationType type) {
    return enabledTypes.contains(type);
  }

  /// Returns true if the current time is within quiet hours.
  bool isWithinQuietHours(DateTime now) {
    if (!quietHoursEnabled ||
        quietHoursStart == null ||
        quietHoursEnd == null) {
      return false;
    }

    final start = _parseTime(quietHoursStart!, now);
    final end = _parseTime(quietHoursEnd!, now);
    final current =
        DateTime(now.year, now.month, now.day, now.hour, now.minute);

    if (start.isBefore(end)) {
      // Same day range (e.g. 09:00 - 17:00).
      return current.isAfter(start) && current.isBefore(end);
    } else {
      // Overnight range (e.g. 22:00 - 07:00).
      return current.isAfter(start) || current.isBefore(end);
    }
  }

  DateTime _parseTime(String time, DateTime base) {
    final parts = time.split(':');
    return DateTime(
      base.year,
      base.month,
      base.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  /// Returns a copy of this preferences with the given changes.
  NotificationPreferences copyWith({
    Set<NotificationType>? enabledTypes,
    bool? quietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    bool? pushEnabled,
    bool? emailEnabled,
    bool? inAppEnabled,
  }) {
    return NotificationPreferences(
      enabledTypes: enabledTypes ?? this.enabledTypes,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
      inAppEnabled: inAppEnabled ?? this.inAppEnabled,
    );
  }

  @override
  String toString() => 'NotificationPreferences(enabledTypes=$enabledTypes, '
      'quietHoursEnabled=$quietHoursEnabled, pushEnabled=$pushEnabled)';
}

/// Service for managing notification preferences.
///
/// Preferences are persisted to flutter_secure_storage so they
/// survive app restarts. The service also provides methods for
/// checking whether a notification should be shown based on the
/// user's preferences and quiet hours.
class NotificationPreferencesService {
  NotificationPreferencesService({required this.storage});

  final FlutterSecureStorage storage;

  static const String _keyPrefix = 'notif_prefs_';
  static const String _keyEnabledTypes = '${_keyPrefix}enabled_types';
  static const String _keyQuietHoursEnabled =
      '${_keyPrefix}quiet_hours_enabled';
  static const String _keyQuietHoursStart = '${_keyPrefix}quiet_hours_start';
  static const String _keyQuietHoursEnd = '${_keyPrefix}quiet_hours_end';
  static const String _keyPushEnabled = '${_keyPrefix}push_enabled';
  static const String _keyEmailEnabled = '${_keyPrefix}email_enabled';
  static const String _keyInAppEnabled = '${_keyPrefix}in_app_enabled';

  NotificationPreferences _preferences = NotificationPreferences();
  final StreamController<NotificationPreferences> _controller =
      StreamController<NotificationPreferences>.broadcast();

  /// Stream of preference changes.
  Stream<NotificationPreferences> get preferencesStream => _controller.stream;

  /// Returns the current preferences.
  NotificationPreferences get preferences => _preferences;

  /// Loads preferences from secure storage.
  Future<NotificationPreferences> loadPreferences() async {
    final enabledTypesStr = await storage.read(key: _keyEnabledTypes);
    final quietHoursEnabled = await storage.read(key: _keyQuietHoursEnabled);
    final quietHoursStart = await storage.read(key: _keyQuietHoursStart);
    final quietHoursEnd = await storage.read(key: _keyQuietHoursEnd);
    final pushEnabled = await storage.read(key: _keyPushEnabled);
    final emailEnabled = await storage.read(key: _keyEmailEnabled);
    final inAppEnabled = await storage.read(key: _keyInAppEnabled);

    final enabledTypes = <NotificationType>{};
    if (enabledTypesStr != null) {
      final labels = enabledTypesStr.split(',');
      for (final label in labels) {
        final type = NotificationType.fromLabel(label.trim());
        enabledTypes.add(type);
      }
    } else {
      // Default: all types enabled.
      enabledTypes.addAll(NotificationType.values);
    }

    return _preferences = NotificationPreferences(
      enabledTypes: enabledTypes,
      quietHoursEnabled: quietHoursEnabled == 'true',
      quietHoursStart: quietHoursStart,
      quietHoursEnd: quietHoursEnd,
      pushEnabled: pushEnabled != 'false',
      emailEnabled: emailEnabled != 'false',
      inAppEnabled: inAppEnabled != 'false',
    );
  }

  /// Saves preferences to secure storage.
  Future<void> savePreferences(NotificationPreferences prefs) async {
    _preferences = prefs;
    _controller.add(prefs);

    await storage.write(
      key: _keyEnabledTypes,
      value: prefs.enabledTypes.map((t) => t.name).join(','),
    );
    await storage.write(
      key: _keyQuietHoursEnabled,
      value: prefs.quietHoursEnabled.toString(),
    );
    await storage.write(
      key: _keyQuietHoursStart,
      value: prefs.quietHoursStart ?? '',
    );
    await storage.write(
      key: _keyQuietHoursEnd,
      value: prefs.quietHoursEnd ?? '',
    );
    await storage.write(
      key: _keyPushEnabled,
      value: prefs.pushEnabled.toString(),
    );
    await storage.write(
      key: _keyEmailEnabled,
      value: prefs.emailEnabled.toString(),
    );
    await storage.write(
      key: _keyInAppEnabled,
      value: prefs.inAppEnabled.toString(),
    );
  }

  /// Toggles a notification type on/off.
  Future<void> toggleType(
    NotificationType type, {
    required bool enabled,
  }) async {
    final types = Set<NotificationType>.from(_preferences.enabledTypes);
    if (enabled) {
      types.add(type);
    } else {
      types.remove(type);
    }
    await savePreferences(_preferences.copyWith(enabledTypes: types));
  }

  /// Sets quiet hours.
  Future<void> setQuietHours({
    required bool enabled,
    String? start,
    String? end,
  }) async {
    await savePreferences(
      _preferences.copyWith(
        quietHoursEnabled: enabled,
        quietHoursStart: start,
        quietHoursEnd: end,
      ),
    );
  }

  /// Sets whether push notifications are enabled globally.
  Future<void> setPushEnabled({required bool enabled}) async {
    await savePreferences(_preferences.copyWith(pushEnabled: enabled));
  }

  /// Returns true if a notification of the given type should be
  /// shown to the user.
  ///
  /// A notification is shown if:
  /// 1. Push notifications are enabled globally
  /// 2. The notification type is enabled
  /// 3. The current time is not within quiet hours
  bool shouldShowNotification(NotificationType type, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();

    if (!_preferences.pushEnabled) return false;
    if (!_preferences.isTypeEnabled(type)) return false;
    if (_preferences.isWithinQuietHours(currentTime)) return false;

    return true;
  }

  /// Disposes the service.
  Future<void> dispose() async {
    await _controller.close();
  }
}

/// Provides a singleton [NotificationPreferencesService].
final notificationPreferencesServiceProvider =
    Provider<NotificationPreferencesService>((ref) {
  return NotificationPreferencesService(
    storage: const FlutterSecureStorage(),
  );
});

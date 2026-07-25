import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Service for preventing screenshots and screen recording on
/// sensitive screens.
///
/// On Android, this uses FLAG_SECURE to prevent screenshots and
/// screen recording. On iOS, this uses a secure text field overlay
/// to blur the app when it goes to the background.
///
/// Usage:
/// ```dart
/// final screenshotService = ref.read(screenshotPreventionServiceProvider);
/// await screenshotService.enableSecureMode();
/// // ... show sensitive content ...
/// await screenshotService.disableSecureMode();
/// ```
class ScreenshotPreventionService {
  ScreenshotPreventionService();

  static const _platform = MethodChannel('com.forgecircle.app/security');

  bool _isSecureMode = false;

  /// Returns true if secure mode is currently enabled.
  bool get isSecureMode => _isSecureMode;

  /// Enables secure mode, preventing screenshots and screen
  /// recording.
  ///
  /// On Android: sets FLAG_SECURE on the activity window.
  /// On iOS: adds a secure text field overlay to the window.
  Future<void> enableSecureMode() async {
    if (_isSecureMode) return;

    try {
      await _platform.invokeMethod('enableSecureMode');
      _isSecureMode = true;
    } on PlatformException {
      // Platform doesn't support secure mode — ignore.
    } on MissingPluginException {
      // Method channel not implemented — ignore (tests).
    }
  }

  /// Disables secure mode, allowing screenshots and screen
  /// recording.
  Future<void> disableSecureMode() async {
    if (!_isSecureMode) return;

    try {
      await _platform.invokeMethod('disableSecureMode');
      _isSecureMode = false;
    } on PlatformException {
      // Platform doesn't support secure mode — ignore.
    } on MissingPluginException {
      // Method channel not implemented — ignore (tests).
    }
  }

  /// Toggles secure mode on or off.
  Future<void> toggleSecureMode() async {
    if (_isSecureMode) {
      await disableSecureMode();
    } else {
      await enableSecureMode();
    }
  }
}

/// Provides a singleton [ScreenshotPreventionService].
final screenshotPreventionServiceProvider =
    Provider<ScreenshotPreventionService>((ref) {
  return ScreenshotPreventionService();
});

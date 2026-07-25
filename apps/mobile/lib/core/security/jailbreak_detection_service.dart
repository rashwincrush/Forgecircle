// ignore_for_file: avoid_slow_async_io

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The security status of the device.
enum DeviceSecurityStatus {
  /// Device is secure (not jailbroken/rooted).
  secure,

  /// Device is jailbroken (iOS) or rooted (Android).
  compromised,

  /// Security status could not be determined.
  unknown,
}

/// Service for detecting jailbroken (iOS) or rooted (Android)
/// devices.
///
/// When a compromised device is detected, the app should:
/// 1. Disable sensitive operations (payments, biometric auth)
/// 2. Show a warning to the user
/// 3. Optionally refuse to run (fail-closed mode)
///
/// The service uses graceful degradation by default — it warns
/// the user but doesn't block app usage. Fail-closed mode can
/// be enabled for high-security scenarios.
class JailbreakDetectionService {
  JailbreakDetectionService({this.failClosed = false});

  /// If true, the app refuses to run on compromised devices.
  /// If false, the app warns but continues (graceful degradation).
  final bool failClosed;

  static const _platform = MethodChannel('com.forgecircle.app/security');

  DeviceSecurityStatus _status = DeviceSecurityStatus.unknown;
  bool _hasChecked = false;

  /// Returns the current device security status.
  DeviceSecurityStatus get status => _status;

  /// Returns true if the device has been checked for jailbreak/root.
  bool get hasChecked => _hasChecked;

  /// Returns true if the device is jailbroken or rooted.
  bool get isCompromised => _status == DeviceSecurityStatus.compromised;

  /// Returns true if the app should refuse to run on this device.
  bool get shouldBlockAccess => failClosed && isCompromised;

  /// Checks if the device is jailbroken (iOS) or rooted (Android).
  ///
  /// Uses both platform-specific checks (via MethodChannel) and
  /// Dart-level file system checks.
  Future<DeviceSecurityStatus> checkDeviceSecurity() async {
    if (Platform.isIOS) {
      _status = await _checkIOSJailbreak();
    } else if (Platform.isAndroid) {
      _status = await _checkAndroidRoot();
    } else {
      _status = DeviceSecurityStatus.unknown;
    }

    _hasChecked = true;
    return _status;
  }

  /// Checks for iOS jailbreak indicators.
  Future<DeviceSecurityStatus> _checkIOSJailbreak() async {
    // 1. Try platform channel check (native iOS code).
    try {
      final result = await _platform.invokeMethod<bool>('checkJailbreak');
      if (result != null) {
        return result
            ? DeviceSecurityStatus.compromised
            : DeviceSecurityStatus.secure;
      }
    } on PlatformException {
      // Fall through to Dart-level checks.
    } on MissingPluginException {
      // Fall through to Dart-level checks.
    }

    // 2. Dart-level file system checks.
    // Check for existence of jailbreak-specific files.
    final jailbreakPaths = [
      '/Applications/Cydia.app',
      '/Applications/Sileo.app',
      '/Applications/Zebra.app',
      '/Applications/Installer.app',
      '/Applications/SSH.app',
      '/Library/MobileSubstrate/MobileSubstrate.dylib',
      '/bin/bash',
      '/usr/sbin/sshd',
      '/etc/apt',
      '/private/var/lib/apt/',
      '/usr/bin/ssh',
      '/private/var/lib/cydia',
      '/private/var/cache/apt/',
      '/private/var/log/syslog',
      '/private/var/tmp/cydia.log',
    ];

    for (final path in jailbreakPaths) {
      try {
        final file = File(path);
        if (await file.exists()) {
          return DeviceSecurityStatus.compromised;
        }
      } on Exception {
        // Ignore file access errors.
      }
    }

    // 3. Check if the app can write outside its sandbox.
    try {
      final testFile = File('/private/jailbreak_test.txt');
      await testFile.writeAsString('test');
      await testFile.delete();
      return DeviceSecurityStatus.compromised;
    } on Exception {
      // Expected: writing outside sandbox should fail on non-jailbroken.
    }

    return DeviceSecurityStatus.secure;
  }

  /// Checks for Android root indicators.
  Future<DeviceSecurityStatus> _checkAndroidRoot() async {
    // 1. Try platform channel check (native Android code).
    try {
      final result = await _platform.invokeMethod<bool>('checkRoot');
      if (result != null) {
        return result
            ? DeviceSecurityStatus.compromised
            : DeviceSecurityStatus.secure;
      }
    } on PlatformException {
      // Fall through to Dart-level checks.
    } on MissingPluginException {
      // Fall through to Dart-level checks.
    }

    // 2. Dart-level file system checks.
    // Check for existence of root-specific files.
    final rootPaths = [
      '/system/app/Superuser.apk',
      '/sbin/su',
      '/system/bin/su',
      '/system/xbin/su',
      '/data/local/xbin/su',
      '/data/local/bin/su',
      '/system/sd/xbin/su',
      '/system/bin/failsafe/su',
      '/data/local/su',
      '/su/bin/su',
      '/system/app/SuperSU.apk',
      '/system/app/RootChecker.apk',
      '/system/etc/init.d/00banner',
      '/system/xbin/busybox',
      '/system/bin/busybox',
      '/data/local/busybox',
    ];

    for (final path in rootPaths) {
      try {
        final file = File(path);
        if (await file.exists()) {
          return DeviceSecurityStatus.compromised;
        }
      } on Exception {
        // Ignore file access errors.
      }
    }

    // 3. Check for the 'su' command.
    try {
      final result = await Process.run('which', ['su']);
      if (result.exitCode == 0) {
        return DeviceSecurityStatus.compromised;
      }
    } on Exception {
      // 'which' command not available or su not found.
    }

    // 4. Check build tags for test-keys.
    try {
      final result = await _platform.invokeMethod<String>('getBuildTags');
      if (result != null && result.contains('test-keys')) {
        return DeviceSecurityStatus.compromised;
      }
    } on PlatformException {
      // Fall through.
    } on MissingPluginException {
      // Fall through.
    }

    return DeviceSecurityStatus.secure;
  }
}

/// Provides a singleton [JailbreakDetectionService].
///
/// Uses graceful degradation by default (failClosed: false).
final jailbreakDetectionServiceProvider =
    Provider<JailbreakDetectionService>((ref) {
  return JailbreakDetectionService();
});

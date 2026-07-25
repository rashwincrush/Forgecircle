import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../security/biometric_service.dart';

/// Manages the app session timeout and lock state.
///
/// When biometric unlock is enabled, the app tracks user activity
/// (taps, scrolls, key presses). After [sessionTimeout] of inactivity,
/// the session is considered expired and the app shows the lock screen.
///
/// The session timeout is only enforced when biometric unlock is
/// enabled — users who haven't opted in are never locked out.
///
/// Usage:
/// - Attach [SessionActivityObserver] to MaterialApp.navigatorObservers
///   to track route-based activity
/// - Call [recordActivity] on user interactions
/// - Watch [sessionManagerProvider] and check [isLocked] to show/hide
///   the lock screen overlay
class SessionManager extends ChangeNotifier {
  SessionManager(this._biometricService);

  final BiometricService _biometricService;

  /// The idle duration after which the session expires.
  static const Duration sessionTimeout = Duration(minutes: 15);

  Timer? _timer;
  bool _isLocked = false;
  bool _biometricEnabled = false;
  bool _initialized = false;

  /// Whether the app is currently locked (showing lock screen).
  bool get isLocked => _isLocked;

  /// Whether biometric unlock is enabled.
  bool get biometricEnabled => _biometricEnabled;

  /// Initializes the session manager by checking if biometric is enabled.
  /// Should be called once on app startup.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _biometricEnabled = await _biometricService.isBiometricEnabled();
    if (_biometricEnabled) {
      _startTimer();
    }
    notifyListeners();
  }

  /// Records user activity and resets the idle timer.
  /// Only has effect if biometric unlock is enabled.
  void recordActivity() {
    if (!_biometricEnabled) return;
    _biometricService.recordActivity();
    _startTimer();
  }

  /// Starts or restarts the idle timer.
  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(sessionTimeout, _lock);
  }

  /// Locks the app.
  void _lock() {
    if (_isLocked) return;
    _isLocked = true;
    notifyListeners();
  }

  /// Unlocks the app after successful biometric/PIN authentication.
  /// Resets the idle timer and records activity.
  Future<void> unlock() async {
    _isLocked = false;
    await _biometricService.recordActivity();
    _startTimer();
    notifyListeners();
  }

  /// Called when the user signs out. Clears the session state.
  Future<void> onSignOut() async {
    _timer?.cancel();
    _isLocked = false;
    await _biometricService.clearSession();
    notifyListeners();
  }

  /// Called when biometric is enabled in settings. Starts tracking.
  Future<void> onBiometricEnabled() async {
    _biometricEnabled = true;
    await _biometricService.recordActivity();
    _startTimer();
    notifyListeners();
  }

  /// Called when biometric is disabled in settings. Stops tracking.
  Future<void> onBiometricDisabled() async {
    _biometricEnabled = false;
    _timer?.cancel();
    _isLocked = false;
    await _biometricService.clearSession();
    notifyListeners();
  }

  /// Called when the app resumes from background. Checks if the
  /// session has expired while in background and locks if so.
  Future<void> onAppResumed() async {
    if (!_biometricEnabled) return;
    final expired = await _biometricService.isSessionExpired(sessionTimeout);
    if (expired) {
      _lock();
    } else {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Provides a singleton [SessionManager].
final sessionManagerProvider = ChangeNotifierProvider<SessionManager>((ref) {
  final biometricService = ref.read(biometricServiceProvider);
  return SessionManager(biometricService);
});

/// A `NavigatorObserver` that records user activity on each navigation
/// event. Attach to `MaterialApp.navigatorObservers`.
class SessionActivityObserver extends NavigatorObserver {
  SessionActivityObserver(this._sessionManager);

  final SessionManager _sessionManager;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _sessionManager.recordActivity();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _sessionManager.recordActivity();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _sessionManager.recordActivity();
  }
}

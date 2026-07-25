import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

/// Manages biometric authentication (Face ID / Touch ID / fingerprint)
/// for the ForgeCircle app.
///
/// Biometric auth is opt-in. When a user enables it from settings, a
/// flag is persisted in secure storage. On subsequent app launches, if
/// the flag is set and the device supports biometrics, the user is
/// prompted to authenticate with biometrics before accessing the app.
///
/// This service does NOT store the Supabase session token — Supabase
/// handles session persistence via its own secure storage. Biometric
/// auth here acts as an additional gate on top of the existing session.
class BiometricService {
  BiometricService({
    LocalAuthentication? localAuth,
    FlutterSecureStorage? storage,
  })  : _localAuth = localAuth ?? LocalAuthentication(),
        _storage = storage ?? const FlutterSecureStorage();

  final LocalAuthentication _localAuth;
  final FlutterSecureStorage _storage;

  /// Secure storage key for the biometric-enabled flag.
  static const _biometricEnabledKey = 'forgecircle.biometric.enabled';

  /// Secure storage key for the last-active timestamp (epoch millis).
  static const _lastActiveKey = 'forgecircle.session.last_active';

  /// Checks whether the device supports biometric authentication and
  /// whether the user has enrolled at least one biometric (fingerprint,
  /// face, iris).
  ///
  /// Returns `false` if the device has no biometric hardware or no
  /// biometrics are enrolled.
  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return canCheck && isDeviceSupported;
    } on Exception {
      return false;
    }
  }

  /// Returns the list of enrolled biometric types (fingerprint, face,
  /// iris). Empty if none are enrolled or if biometrics are unavailable.
  Future<List<BiometricType>> enrolledBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } on Exception {
      return const [];
    }
  }

  /// Prompts the user for biometric authentication.
  ///
  /// [reason] is shown to the user in the system biometric prompt.
  /// Returns `true` if authentication succeeded, `false` if the user
  /// cancelled or failed.
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _localAuth.authenticate(
        authMessages: <AuthMessages>[
          const AndroidAuthMessages(
            signInTitle: 'Authenticate to continue',
            biometricHint: '',
          ),
          const IOSAuthMessages(
            cancelButton: 'Cancel',
          ),
        ],
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
        localizedReason: reason,
      );
    } on Exception {
      return false;
    }
  }

  // ── Opt-in preference ──────────────────────────────────────────────

  /// Returns `true` if the user has enabled biometric auth in settings.
  Future<bool> isBiometricEnabled() async {
    final value = await _storage.read(key: _biometricEnabledKey);
    return value == 'true';
  }

  /// Enables biometric auth. Called when the user toggles the biometric
  /// switch in settings to ON.
  Future<void> enableBiometric() async {
    await _storage.write(key: _biometricEnabledKey, value: 'true');
  }

  /// Disables biometric auth. Called when the user toggles the biometric
  /// switch in settings to OFF, or when biometric authentication fails
  /// repeatedly.
  Future<void> disableBiometric() async {
    await _storage.delete(key: _biometricEnabledKey);
  }

  // ── Session timeout tracking ───────────────────────────────────────

  /// Records the current time as the last-active timestamp. Called by
  /// the session manager on each user interaction.
  Future<void> recordActivity() async {
    await _storage.write(
      key: _lastActiveKey,
      value: DateTime.now().millisecondsSinceEpoch.toString(),
    );
  }

  /// Returns the last-active timestamp, or null if no activity has been
  /// recorded (e.g. first launch).
  Future<DateTime?> lastActiveAt() async {
    final value = await _storage.read(key: _lastActiveKey);
    if (value == null) return null;
    final millis = int.tryParse(value);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  /// Returns `true` if the session has been idle for longer than
  /// [timeout]. Uses [lastActiveAt] to determine the idle duration.
  Future<bool> isSessionExpired(Duration timeout) async {
    final lastActive = await lastActiveAt();
    if (lastActive == null) return false;
    final elapsed = DateTime.now().difference(lastActive);
    return elapsed > timeout;
  }

  /// Clears the last-active timestamp. Called on sign-out.
  Future<void> clearSession() async {
    await _storage.delete(key: _lastActiveKey);
  }
}

/// Provides a singleton [BiometricService].
final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService();
});

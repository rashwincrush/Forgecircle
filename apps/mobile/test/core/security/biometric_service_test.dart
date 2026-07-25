import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/security/biometric_service.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalAuth extends Mock implements LocalAuthentication {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late _MockLocalAuth localAuth;
  late _MockSecureStorage storage;

  setUpAll(() {
    registerFallbackValue(const <AuthMessages>[]);
    registerFallbackValue(const AuthenticationOptions());
  });

  setUp(() {
    localAuth = _MockLocalAuth();
    storage = _MockSecureStorage();
  });

  group('BiometricService.isBiometricAvailable', () {
    test('returns true when canCheckBiometrics and isDeviceSupported',
        () async {
      when(() => localAuth.canCheckBiometrics).thenAnswer((_) async => true);
      when(() => localAuth.isDeviceSupported()).thenAnswer((_) async => true);

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(await service.isBiometricAvailable(), isTrue);
    });

    test('returns false when canCheckBiometrics is false', () async {
      when(() => localAuth.canCheckBiometrics).thenAnswer((_) async => false);
      when(() => localAuth.isDeviceSupported()).thenAnswer((_) async => true);

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(await service.isBiometricAvailable(), isFalse);
    });

    test('returns false when platform throws', () async {
      when(() => localAuth.canCheckBiometrics)
          .thenThrow(PlatformException(code: 'unavailable'));
      when(() => localAuth.isDeviceSupported()).thenAnswer((_) async => true);

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(await service.isBiometricAvailable(), isFalse);
    });
  });

  group('BiometricService.enrolledBiometrics', () {
    test('returns enrolled list when available', () async {
      when(() => localAuth.getAvailableBiometrics())
          .thenAnswer((_) async => [BiometricType.fingerprint]);

      final service = BiometricService(localAuth: localAuth, storage: storage);
      final result = await service.enrolledBiometrics();
      expect(result, contains(BiometricType.fingerprint));
    });

    test('returns empty list when platform throws', () async {
      when(() => localAuth.getAvailableBiometrics())
          .thenThrow(PlatformException(code: 'unavailable'));

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(await service.enrolledBiometrics(), isEmpty);
    });
  });

  group('BiometricService.authenticate', () {
    test('returns true on successful authentication', () async {
      when(
        () => localAuth.authenticate(
          authMessages: any(named: 'authMessages'),
          options: any(named: 'options'),
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => true);

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(await service.authenticate(reason: 'Unlock app'), isTrue);
    });

    test('returns false on failed authentication', () async {
      when(
        () => localAuth.authenticate(
          authMessages: any(named: 'authMessages'),
          options: any(named: 'options'),
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => false);

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(await service.authenticate(reason: 'Unlock app'), isFalse);
    });

    test('returns false when platform throws', () async {
      when(
        () => localAuth.authenticate(
          authMessages: any(named: 'authMessages'),
          options: any(named: 'options'),
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenThrow(PlatformException(code: 'locked_out'));

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(await service.authenticate(reason: 'Unlock app'), isFalse);
    });
  });

  group('BiometricService opt-in preference', () {
    test('isBiometricEnabled returns false when not set', () async {
      when(
        () => storage.read(key: 'forgecircle.biometric.enabled'),
      ).thenAnswer((_) async => null);

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(await service.isBiometricEnabled(), isFalse);
    });

    test('isBiometricEnabled returns true when set to "true"', () async {
      when(() => storage.read(key: 'forgecircle.biometric.enabled'))
          .thenAnswer((_) async => 'true');

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(await service.isBiometricEnabled(), isTrue);
    });

    test('enableBiometric writes "true"', () async {
      when(
        () => storage.write(
          key: 'forgecircle.biometric.enabled',
          value: 'true',
        ),
      ).thenAnswer((_) async {});

      final service = BiometricService(localAuth: localAuth, storage: storage);
      await service.enableBiometric();
      verify(
        () => storage.write(
          key: 'forgecircle.biometric.enabled',
          value: 'true',
        ),
      ).called(1);
    });

    test('disableBiometric deletes the key', () async {
      when(() => storage.delete(key: 'forgecircle.biometric.enabled'))
          .thenAnswer((_) async {});

      final service = BiometricService(localAuth: localAuth, storage: storage);
      await service.disableBiometric();
      verify(() => storage.delete(key: 'forgecircle.biometric.enabled'))
          .called(1);
    });
  });

  group('BiometricService session timeout', () {
    test('isSessionExpired returns false when no last-active recorded',
        () async {
      when(() => storage.read(key: 'forgecircle.session.last_active'))
          .thenAnswer((_) async => null);

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(
        await service.isSessionExpired(const Duration(minutes: 15)),
        isFalse,
      );
    });

    test('isSessionExpired returns true when idle > timeout', () async {
      final oldTime = DateTime.now().subtract(const Duration(minutes: 20));
      when(() => storage.read(key: 'forgecircle.session.last_active'))
          .thenAnswer((_) async => oldTime.millisecondsSinceEpoch.toString());

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(
        await service.isSessionExpired(const Duration(minutes: 15)),
        isTrue,
      );
    });

    test('isSessionExpired returns false when idle < timeout', () async {
      final recentTime = DateTime.now().subtract(const Duration(minutes: 5));
      final recentMillis = recentTime.millisecondsSinceEpoch.toString();
      when(() => storage.read(key: 'forgecircle.session.last_active'))
          .thenAnswer((_) async => recentMillis);

      final service = BiometricService(localAuth: localAuth, storage: storage);
      expect(
        await service.isSessionExpired(const Duration(minutes: 15)),
        isFalse,
      );
    });

    test('clearSession deletes the last-active key', () async {
      when(() => storage.delete(key: 'forgecircle.session.last_active'))
          .thenAnswer((_) async {});

      final service = BiometricService(localAuth: localAuth, storage: storage);
      await service.clearSession();
      verify(() => storage.delete(key: 'forgecircle.session.last_active'))
          .called(1);
    });
  });
}

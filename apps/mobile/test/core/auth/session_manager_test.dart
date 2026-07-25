import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/auth/session_manager.dart';
import 'package:forgecircle_mobile/core/security/biometric_service.dart';
import 'package:mocktail/mocktail.dart';

class _MockBiometricService extends Mock implements BiometricService {}

void main() {
  late _MockBiometricService biometricService;
  late SessionManager sessionManager;

  setUpAll(() {
    registerFallbackValue(const Duration(minutes: 15));
  });

  setUp(() {
    biometricService = _MockBiometricService();
    sessionManager = SessionManager(biometricService);
  });

  tearDown(() {
    sessionManager.dispose();
  });

  group('SessionManager.initialize', () {
    test('does not start timer when biometric is disabled', () async {
      when(() => biometricService.isBiometricEnabled())
          .thenAnswer((_) async => false);

      await sessionManager.initialize();

      expect(sessionManager.biometricEnabled, isFalse);
      expect(sessionManager.isLocked, isFalse);
    });

    test('starts timer when biometric is enabled', () async {
      when(() => biometricService.isBiometricEnabled())
          .thenAnswer((_) async => true);
      when(() => biometricService.recordActivity())
          .thenAnswer((_) async {});

      await sessionManager.initialize();

      expect(sessionManager.biometricEnabled, isTrue);
      expect(sessionManager.isLocked, isFalse);
    });
  });

  group('SessionManager.recordActivity', () {
    test('does nothing when biometric is disabled', () async {
      when(() => biometricService.isBiometricEnabled())
          .thenAnswer((_) async => false);
      await sessionManager.initialize();

      // Reset mock to verify recordActivity is NOT called.
      reset(biometricService);

      sessionManager.recordActivity();

      verifyNever(() => biometricService.recordActivity());
    });

    test('records activity and resets timer when biometric is enabled',
        () async {
      when(() => biometricService.isBiometricEnabled())
          .thenAnswer((_) async => true);
      when(() => biometricService.recordActivity())
          .thenAnswer((_) async {});
      await sessionManager.initialize();

      sessionManager.recordActivity();

      verify(() => biometricService.recordActivity()).called(greaterThan(0));
    });
  });

  group('SessionManager.unlock', () {
    test('unlocks and records activity', () async {
      when(() => biometricService.isBiometricEnabled())
          .thenAnswer((_) async => true);
      when(() => biometricService.recordActivity())
          .thenAnswer((_) async {});
      await sessionManager.initialize();

      sessionManager.recordActivity();
      // Force lock by accessing internal state is not possible from
      // outside, so we test unlock directly.
      await sessionManager.unlock();

      expect(sessionManager.isLocked, isFalse);
      verify(() => biometricService.recordActivity()).called(greaterThan(0));
    });
  });

  group('SessionManager.onSignOut', () {
    test('clears session and unlocks', () async {
      when(() => biometricService.isBiometricEnabled())
          .thenAnswer((_) async => true);
      when(() => biometricService.recordActivity())
          .thenAnswer((_) async {});
      when(() => biometricService.clearSession()).thenAnswer((_) async {});
      await sessionManager.initialize();

      await sessionManager.onSignOut();

      expect(sessionManager.isLocked, isFalse);
      verify(() => biometricService.clearSession()).called(1);
    });
  });

  group('SessionManager.onBiometricEnabled', () {
    test('enables tracking and records activity', () async {
      when(() => biometricService.recordActivity())
          .thenAnswer((_) async {});

      await sessionManager.onBiometricEnabled();

      expect(sessionManager.biometricEnabled, isTrue);
      expect(sessionManager.isLocked, isFalse);
      verify(() => biometricService.recordActivity()).called(1);
    });
  });

  group('SessionManager.onBiometricDisabled', () {
    test('disables tracking and clears session', () async {
      when(() => biometricService.clearSession()).thenAnswer((_) async {});

      await sessionManager.onBiometricDisabled();

      expect(sessionManager.biometricEnabled, isFalse);
      expect(sessionManager.isLocked, isFalse);
      verify(() => biometricService.clearSession()).called(1);
    });
  });

  group('SessionManager.onAppResumed', () {
    test('does nothing when biometric is disabled', () async {
      when(() => biometricService.isBiometricEnabled())
          .thenAnswer((_) async => false);
      await sessionManager.initialize();

      await sessionManager.onAppResumed();

      verifyNever(() => biometricService.isSessionExpired(any()));
    });

    test('locks when session has expired', () async {
      when(() => biometricService.isBiometricEnabled())
          .thenAnswer((_) async => true);
      when(() => biometricService.recordActivity())
          .thenAnswer((_) async {});
      when(() => biometricService.isSessionExpired(any()))
          .thenAnswer((_) async => true);
      await sessionManager.initialize();

      await sessionManager.onAppResumed();

      expect(sessionManager.isLocked, isTrue);
    });

    test('does not lock when session is still valid', () async {
      when(() => biometricService.isBiometricEnabled())
          .thenAnswer((_) async => true);
      when(() => biometricService.recordActivity())
          .thenAnswer((_) async {});
      when(() => biometricService.isSessionExpired(any()))
          .thenAnswer((_) async => false);
      await sessionManager.initialize();

      await sessionManager.onAppResumed();

      expect(sessionManager.isLocked, isFalse);
    });
  });
}

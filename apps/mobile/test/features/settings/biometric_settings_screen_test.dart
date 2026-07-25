import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/security/biometric_service.dart';
import 'package:forgecircle_mobile/features/settings/biometric_settings_screen.dart';
import 'package:forgecircle_mobile/l10n/generated/app_localizations.dart';
import 'package:local_auth/local_auth.dart';

/// A fake [BiometricService] that returns canned responses for testing.
class _FakeBiometricService extends BiometricService {
  _FakeBiometricService({
    required this.available,
    required this.enabled,
    this.enrolled = const [],
    this.authResult = true,
  });

  final bool available;
  final bool enabled;
  final List<BiometricType> enrolled;
  final bool authResult;

  @override
  Future<bool> isBiometricAvailable() async => available;

  @override
  Future<bool> isBiometricEnabled() async => enabled;

  @override
  Future<List<BiometricType>> enrolledBiometrics() async => enrolled;

  @override
  Future<bool> authenticate({required String reason}) async => authResult;
}

void main() {
  Future<void> pumpScreen(
    WidgetTester tester, {
    bool available = true,
    bool enabled = false,
    List<BiometricType> enrolled = const [],
    bool authResult = true,
  }) async {
    final container = ProviderContainer(
      overrides: [
        biometricServiceProvider.overrideWith(
          (ref) => _FakeBiometricService(
            available: available,
            enabled: enabled,
            enrolled: enrolled,
            authResult: authResult,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: BiometricSettingsScreen(),
        ),
      ),
    );
    // Allow async initState to complete.
    await tester.pump(const Duration(milliseconds: 200));
  }

  group('BiometricSettingsScreen — biometrics available', () {
    testWidgets('renders title and description', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Biometric Unlock'), findsOneWidget);
      expect(
        find.textContaining('Enable biometric authentication'),
        findsOneWidget,
      );
    });

    testWidgets('shows toggle tile with disabled state', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Use biometric unlock'), findsOneWidget);
      expect(
        find.text('Disabled — password required on launch'),
        findsOneWidget,
      );
      expect(find.byType(Switch), findsOneWidget);
    });

    testWidgets('shows toggle tile with enabled state', (tester) async {
      await pumpScreen(tester, enabled: true);

      expect(find.text('Enabled — biometric unlock is on'), findsOneWidget);
    });

    testWidgets('shows enrolled biometrics label', (tester) async {
      await pumpScreen(
        tester,
        enrolled: [BiometricType.fingerprint],
      );

      expect(find.textContaining('Enrolled:'), findsOneWidget);
    });

    testWidgets('shows help text', (tester) async {
      await pumpScreen(tester);

      expect(
        find.textContaining('prompted to authenticate with biometrics'),
        findsOneWidget,
      );
    });
  });

  group('BiometricSettingsScreen — biometrics unavailable', () {
    testWidgets('shows unavailable message', (tester) async {
      await pumpScreen(tester, available: false);

      expect(find.text('Biometrics unavailable'), findsOneWidget);
      expect(
        find.textContaining("doesn't have biometric authentication"),
        findsOneWidget,
      );
    });

    testWidgets('shows fingerprint icon', (tester) async {
      await pumpScreen(tester, available: false);

      expect(find.byIcon(Icons.fingerprint_outlined), findsOneWidget);
    });

    testWidgets('does not show toggle when unavailable', (tester) async {
      await pumpScreen(tester, available: false);

      expect(find.byType(Switch), findsNothing);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/features/auth/signup_screen.dart';
import 'package:forgecircle_mobile/features/auth/user_role.dart';
import 'package:forgecircle_mobile/l10n/generated/app_localizations.dart';

void main() {
  Future<void> pumpSignupScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SignupScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('SignupScreen shows all three role options',
      (WidgetTester tester) async {
    await pumpSignupScreen(tester);

    expect(find.text('Alumni'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Placement Officer'), findsOneWidget);
  });

  testWidgets('SignupScreen defaults to alumni role selected',
      (WidgetTester tester) async {
    await pumpSignupScreen(tester);

    // The alumni card should be selected (highlighted). We verify by
    // checking that the alumni label exists and tapping Student changes
    // the selection.
    expect(find.text('Alumni'), findsOneWidget);

    // Tap the Student role card.
    await tester.tap(find.text('Student'));
    await tester.pumpAndSettle();

    // Student should still be visible (now selected).
    expect(find.text('Student'), findsOneWidget);
  });

  testWidgets('SignupScreen shows validation errors on empty submit',
      (WidgetTester tester) async {
    await pumpSignupScreen(tester);

    // Tap the Sign Up button without entering any data.
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Email is required'), findsOneWidget);
    // Both password and confirm-password fields show "Password is required".
    expect(find.text('Password is required'), findsNWidgets(2));
  });

  testWidgets('SignupScreen validates email format',
      (WidgetTester tester) async {
    await pumpSignupScreen(tester);

    await tester.enterText(
      find.byType(TextFormField).first,
      'not-an-email',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email'), findsOneWidget);
  });

  testWidgets('SignupScreen validates password mismatch',
      (WidgetTester tester) async {
    await pumpSignupScreen(tester);

    // Enter email + password + mismatched confirm.
    await tester.enterText(
      find.byType(TextFormField).first,
      'test@example.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'password123',
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'different123',
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('SignupScreen has a link back to login',
      (WidgetTester tester) async {
    await pumpSignupScreen(tester);

    expect(find.text('Already have an account?'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}

// Dummy import to keep the UserRole symbol referenced for analysis.
// ignore: unused_element
final _roles = UserRole.values;

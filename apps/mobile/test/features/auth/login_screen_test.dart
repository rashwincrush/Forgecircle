import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/features/auth/login_screen.dart';
import 'package:forgecircle_mobile/l10n/generated/app_localizations.dart';

void main() {
  Future<void> pumpLoginScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('LoginScreen shows validation errors on empty submit',
      (WidgetTester tester) async {
    await pumpLoginScreen(tester);

    // Tap the Sign In button without entering any data.
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();

    // Validation errors should appear.
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('LoginScreen validates email format',
      (WidgetTester tester) async {
    await pumpLoginScreen(tester);

    await tester.enterText(
      find.byType(TextFormField).first,
      'not-an-email',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email'), findsOneWidget);
  });

  testWidgets('LoginScreen has a link to signup', (WidgetTester tester) async {
    await pumpLoginScreen(tester);

    expect(find.text("Don't have an account?"), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
  });

  testWidgets('LoginScreen shows Google and Apple OAuth buttons',
      (WidgetTester tester) async {
    await pumpLoginScreen(tester);

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.byIcon(Icons.apple), findsOneWidget);
  });

  testWidgets('LoginScreen shows "or continue with" divider',
      (WidgetTester tester) async {
    await pumpLoginScreen(tester);

    expect(find.text('or continue with'), findsOneWidget);
    expect(find.byType(Divider), findsNWidgets(2));
  });
}

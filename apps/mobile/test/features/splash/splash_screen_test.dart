import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/features/splash/splash_screen.dart';
import 'package:forgecircle_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('SplashScreen renders logo, wordmark, and loading indicator',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: SplashScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Wordmark
    expect(find.text('ForgeCircle'), findsOneWidget);
    // Tagline / subtitle
    expect(find.text('Your alumni network, anywhere'), findsOneWidget);
    // Logo icon
    expect(find.byIcon(Icons.diversity_3), findsOneWidget);
    // Loading indicator
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}

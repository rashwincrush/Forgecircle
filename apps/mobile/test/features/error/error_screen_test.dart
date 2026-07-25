import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/features/error/error_screen.dart';
import 'package:forgecircle_mobile/l10n/generated/app_localizations.dart';

void main() {
  Future<void> pumpErrorScreen(
    WidgetTester tester, {
    ErrorKind kind = ErrorKind.notFound,
  }) async {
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
          home: ErrorScreen(kind: kind),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('ErrorScreen — 404 (notFound)', () {
    testWidgets('renders 404 code and title', (tester) async {
      await pumpErrorScreen(tester);

      expect(find.text('404'), findsOneWidget);
      expect(find.text('Page not found'), findsOneWidget);
    });

    testWidgets('renders description and action buttons', (tester) async {
      await pumpErrorScreen(tester);

      expect(
        find.text(
          "The page you're looking for doesn't exist or may have moved.",
        ),
        findsOneWidget,
      );
      expect(find.text('Go home'), findsOneWidget);
      expect(find.text('Go back'), findsOneWidget);
    });

    testWidgets('shows explore_off icon for notFound', (tester) async {
      await pumpErrorScreen(tester);

      expect(find.byIcon(Icons.explore_off), findsOneWidget);
    });
  });

  group('ErrorScreen — 403 (unauthorized)', () {
    testWidgets('renders 403 code and title', (tester) async {
      await pumpErrorScreen(tester, kind: ErrorKind.unauthorized);

      expect(find.text('403'), findsOneWidget);
      expect(find.text('Access denied'), findsOneWidget);
    });

    testWidgets('renders unauthorized message', (tester) async {
      await pumpErrorScreen(tester, kind: ErrorKind.unauthorized);

      expect(
        find.text("You don't have permission to access this page."),
        findsOneWidget,
      );
    });

    testWidgets('shows lock_outline icon for unauthorized', (tester) async {
      await pumpErrorScreen(tester, kind: ErrorKind.unauthorized);

      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    });
  });
}

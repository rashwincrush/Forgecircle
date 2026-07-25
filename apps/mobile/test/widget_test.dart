import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/app.dart';
import 'package:forgecircle_mobile/core/auth/auth_provider.dart';
import 'package:forgecircle_mobile/core/auth/auth_state.dart';

void main() {
  testWidgets('App redirects to login when unauthenticated',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AuthUnauthenticated()),
          ),
        ],
        child: const ForgeCircleApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Login screen should be shown with the ForgeCircle title and
    // Sign In button.
    expect(find.text('ForgeCircle'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('Sign Up'), findsWidgets);
  });

  testWidgets('App shows loading while auth state is resolving',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => const Stream.empty(),
          ),
        ],
        child: const ForgeCircleApp(),
      ),
    );
    await tester.pump();

    // While auth is loading, a CircularProgressIndicator should be visible.
    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });
}

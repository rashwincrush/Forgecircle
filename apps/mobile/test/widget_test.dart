import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/app.dart';
import 'package:forgecircle_mobile/core/auth/auth_provider.dart';
import 'package:forgecircle_mobile/core/auth/auth_state.dart';

void main() {
  testWidgets('App renders ForgeCircle title', (WidgetTester tester) async {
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
    expect(find.text('ForgeCircle'), findsOneWidget);
  });
}

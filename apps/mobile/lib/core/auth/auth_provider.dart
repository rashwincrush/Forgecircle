import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import 'auth_state.dart';

/// A stream of [AppAuthState] that mirrors the Supabase auth lifecycle.
///
/// The stream starts with [AuthLoading] and then emits either
/// [AuthAuthenticated] or [AuthUnauthenticated] for every auth event.
///
/// This provider is intended to be overridden in tests.
final authStateProvider = StreamProvider<AppAuthState>((ref) {
  final client = supabase.Supabase.instance.client;
  final controller = StreamController<AppAuthState>.broadcast()
    ..add(const AuthLoading());

  final subscription = client.auth.onAuthStateChange.listen(
    (supabase.AuthState event) => controller.add(_mapEvent(event)),
    onError: (Object error) => controller.add(AuthError(error)),
    onDone: controller.close,
  );

  ref.onDispose(() async {
    await subscription.cancel();
    await controller.close();
  });

  return controller.stream;
});

AppAuthState _mapEvent(supabase.AuthState event) {
  final session = event.session;
  final user = session?.user;
  if (user != null) {
    return AuthAuthenticated(user);
  }
  return const AuthUnauthenticated();
}

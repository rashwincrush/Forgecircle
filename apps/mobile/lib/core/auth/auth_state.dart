import 'package:supabase_flutter/supabase_flutter.dart';

sealed class AppAuthState {
  const AppAuthState();
}

final class AuthInitial extends AppAuthState {
  const AuthInitial();
}

final class AuthLoading extends AppAuthState {
  const AuthLoading();
}

final class AuthAuthenticated extends AppAuthState {
  const AuthAuthenticated(this.user);

  final User user;
}

final class AuthUnauthenticated extends AppAuthState {
  const AuthUnauthenticated();
}

final class AuthError extends AppAuthState {
  const AuthError(this.error);

  final Object error;
}

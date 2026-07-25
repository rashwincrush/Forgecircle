import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Wraps Supabase auth operations (sign in, sign up, sign out, password
/// reset) so feature widgets don't depend directly on the Supabase client.
///
/// All methods throw on failure — callers are expected to catch and surface
/// errors via the UI.
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  /// Signs in with email and password.
  Future<Session> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final session = response.session;
    if (session == null) {
      throw const AuthException('Sign-in failed: no session returned');
    }
    return session;
  }

  /// Signs up with email and password. If email confirmation is enabled
  /// on the Supabase project, the returned session will be null and the
  /// user must confirm their email before logging in.
  ///
  /// The optional [role] is stored in the user's `user_metadata` so the
  /// backend can create the appropriate profile row on first login.
  /// Allowed values: 'alumni', 'student', 'placement_officer'.
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? role,
  }) async {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: role == null ? null : {'role': role},
    );
  }

  /// Sends a password-reset email to the given address.
  Future<void> resetPassword(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Returns the current user, or null if not authenticated.
  User? get currentUser => _client.auth.currentUser;
}

/// Provides a singleton [AuthRepository] backed by the Supabase client.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(Supabase.instance.client);
});

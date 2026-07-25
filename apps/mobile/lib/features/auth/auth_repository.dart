import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Wraps Supabase auth operations (sign in, sign up, sign out, password
/// reset, OAuth) so feature widgets don't depend directly on the Supabase
/// client.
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

  /// Launches the Google OAuth flow via the system browser / native
  /// auth sheet. The [redirectTo] deep-link URL must be registered in
  /// the Supabase dashboard under Auth > URL Configuration.
  ///
  /// On success the auth state change will fire and the router redirect
  /// will send the user to the dashboard. Throws on failure.
  Future<void> signInWithGoogle({required String redirectTo}) async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: redirectTo,
    );
  }

  /// Launches the Apple Sign-In OAuth flow via the system browser /
  /// native auth sheet. The [redirectTo] deep-link URL must be
  /// registered in the Supabase dashboard under Auth > URL
  /// Configuration.
  ///
  /// On success the auth state change will fire and the router redirect
  /// will send the user to the dashboard. Throws on failure.
  Future<void> signInWithApple({required String redirectTo}) async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.apple,
      redirectTo: redirectTo,
    );
  }

  // ── Account linking ────────────────────────────────────────────────

  /// Links a Google OAuth identity to the currently signed-in user's
  /// account.
  ///
  /// This allows a user who originally signed up with email/password to
  /// later link their Google account so they can sign in with either
  /// method. The user must be authenticated before calling this method.
  ///
  /// The [redirectTo] deep-link URL must be registered in the Supabase
  /// dashboard. Throws on failure.
  Future<void> linkGoogleIdentity({required String redirectTo}) async {
    await _client.auth.linkIdentity(
      OAuthProvider.google,
      redirectTo: redirectTo,
    );
  }

  /// Links an Apple OAuth identity to the currently signed-in user's
  /// account.
  ///
  /// Same as [linkGoogleIdentity] but for Apple Sign-In. The user must
  /// be authenticated before calling this method. Throws on failure.
  Future<void> linkAppleIdentity({required String redirectTo}) async {
    await _client.auth.linkIdentity(
      OAuthProvider.apple,
      redirectTo: redirectTo,
    );
  }

  /// Unlinks an OAuth identity from the currently signed-in user's
  /// account.
  ///
  /// The [provider] must be one of 'google' or 'apple'. The user must
  /// have at least one other identity (email/password or another OAuth
  /// provider) remaining after unlinking, otherwise Supabase will reject
  /// the request.
  ///
  /// Throws on failure.
  Future<void> unlinkIdentity({required String provider}) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Not authenticated');
    }
    final identity = user.identities?.firstWhere(
      (id) => id.provider == provider,
      orElse: () => throw AuthException('No linked identity for $provider'),
    );
    if (identity == null) {
      throw AuthException('No linked identity for $provider');
    }
    await _client.auth.unlinkIdentity(identity);
  }

  /// Returns the list of OAuth identities linked to the current user.
  ///
  /// Each identity is a map with 'provider' (e.g. 'google', 'apple')
  /// and 'identity_id' keys. Returns an empty list if the user has no
  /// linked OAuth identities (e.g. email/password only).
  List<Map<String, dynamic>> get linkedIdentities {
    final user = _client.auth.currentUser;
    if (user == null) return [];
    return user.identities
            ?.map(
              (id) => {
                'provider': id.provider,
                'identity_id': id.identityId,
                'email': id.identityData?['email'],
              },
            )
            .toList() ??
        const [];
  }

  /// Returns true if the current user has a linked identity for the
  /// given [provider] (e.g. 'google', 'apple').
  bool hasLinkedIdentity(String provider) {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    return user.identities?.any((id) => id.provider == provider) ?? false;
  }
}

/// Provides a singleton [AuthRepository] backed by the Supabase client.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(Supabase.instance.client);
});

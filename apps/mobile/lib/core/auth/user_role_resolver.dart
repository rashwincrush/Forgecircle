import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/user_role.dart';

/// Resolves the [UserRole] for a Supabase [User].
///
/// The role is read from (in priority order):
/// 1. `user.userMetadata['role']` — set at signup via AuthRepository.signUp
/// 2. `user.appMetadata['provider']` — fallback for OAuth users (not yet
///    mapped to a ForgeCircle role, so falls back to alumni)
///
/// For OAuth users who don't have a role in their metadata, the backend
/// should set the role in a post-signup trigger. Until that trigger
/// fires, we default to [UserRole.alumni] so the user is never stuck.
abstract final class UserRoleResolver {
  /// Returns the role for the given [user], or [UserRole.alumni] if no
  /// role is set.
  static UserRole resolve(User? user) {
    if (user == null) return UserRole.alumni;
    final raw = user.userMetadata?['role'] as String?;
    return UserRole.fromString(raw);
  }

  /// Returns the route path for the given [role]'s dashboard.
  ///
  /// Each role gets its own top-level route so the navigation stack
  /// stays clean and role-specific deep-links work.
  static String dashboardPathFor(UserRole role) {
    return switch (role) {
      UserRole.alumni => '/alumni',
      UserRole.student => '/student',
      UserRole.placementOfficer => '/placement-officer',
    };
  }

  /// Returns the route path for the given [user]'s dashboard, resolving
  /// the role first.
  static String dashboardPathForUser(User? user) {
    return dashboardPathFor(resolve(user));
  }
}

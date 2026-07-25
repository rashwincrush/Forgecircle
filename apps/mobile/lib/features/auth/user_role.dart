/// User roles in the ForgeCircle alumni network.
///
/// Maps to the `account_type` column on `public.profiles`. The role is
/// chosen at signup and stored in the user's Supabase `user_metadata`
/// so the backend can create the appropriate profile row.
enum UserRole {
  /// A graduated member of the alumni network.
  alumni('alumni', 'Alumni'),

  /// A current student.
  student('student', 'Student'),

  /// A placement officer who manages jobs and applications.
  placementOfficer('placement_officer', 'Placement Officer');

  const UserRole(this.value, this.label);

  /// The string value stored in `user_metadata` and `account_type`.
  final String value;

  /// Human-readable label for UI display.
  final String label;

  /// Parses a role from its [value]. Falls back to [alumni] for unknown
  /// values so we never crash on a stale or unexpected role string.
  static UserRole fromString(String? raw) {
    return switch (raw) {
      'alumni' => alumni,
      'student' => student,
      'placement_officer' => placementOfficer,
      _ => alumni,
    };
  }
}

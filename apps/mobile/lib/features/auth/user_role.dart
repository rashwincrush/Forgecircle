/// User roles in the ForgeCircle alumni network.
///
/// Maps to the `account_type` column on `public.profiles` and the
/// `app_role_enum` Postgres enum. The role is chosen at signup (for
/// self-service roles) or provisioned by an admin (for admin/super_admin).
///
/// Self-service roles (selectable at signup):
/// - [alumni] — graduated member of the alumni network
/// - [student] — current student
/// - [placementOfficer] — manages jobs and applications
///
/// Provisioned roles (not selectable at signup):
/// - [employer] — external employer who posts jobs
/// - [admin] — platform administrator
/// - [superAdmin] — super administrator with full access
enum UserRole {
  /// A graduated member of the alumni network.
  alumni('alumni', 'Alumni'),

  /// A current student.
  student('student', 'Student'),

  /// A placement officer who manages jobs and applications.
  placementOfficer('placement_officer', 'Placement Officer'),

  /// An external employer who posts jobs and manages applications.
  employer('employer', 'Employer'),

  /// A platform administrator.
  admin('admin', 'Program Admin'),

  /// A super administrator with full access.
  superAdmin('super_admin', 'Platform Owner');

  const UserRole(this.value, this.label);

  /// The string value stored in `user_metadata` and `account_type`.
  final String value;

  /// Human-readable label for UI display.
  final String label;

  /// Whether this role is self-service (selectable at signup).
  ///
  /// Admin and super_admin roles are provisioned through the admin
  /// panel, not self-selected at signup.
  bool get isSelfService =>
      this == alumni || this == student || this == placementOfficer;

  /// Parses a role from its [value]. Falls back to [alumni] for unknown
  /// values so we never crash on a stale or unexpected role string.
  static UserRole fromString(String? raw) {
    return switch (raw) {
      'alumni' => alumni,
      'student' => student,
      'placement_officer' => placementOfficer,
      'employer' => employer,
      'admin' => admin,
      'super_admin' => superAdmin,
      _ => alumni,
    };
  }

  /// The roles that can be selected at the signup screen.
  static List<UserRole> get signupRoles => [alumni, student, placementOfficer];
}

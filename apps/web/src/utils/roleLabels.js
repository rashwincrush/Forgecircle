// roleLabels.js — UI display constants for canonical roles
//
// These are presentation-only constants for rendering role labels in dropdowns,
// tables, and UI text. They are NOT used for access control. The backend (RLS +
// protected RPCs) is the sole authority.
//
// Extracted from roles.js on 2026-07-28 to separate display concerns from
// routing and identity concerns.

/** Canonical tenant_role_enum values in ascending order of privilege (least → most). */
export const TENANT_ROLES = [
  'student',
  'alumni',
  'employer',
  'placement_officer',
  'admin',
  'institute_admin',
  'institute_owner',
];

/** Canonical platform roles. */
export const PLATFORM_ROLES = [
  'platform_owner',
  'platform_admin',
  'customer_success_manager',
  'account_manager',
  'implementation_officer',
  'platform_support',
];

/** All roles accepted by the runtime validators. */
export const ALL_ROLES = [...PLATFORM_ROLES, ...TENANT_ROLES];

/**
 * UI labels for canonical roles.
 * Each canonical role has a distinct, non-generic display label.
 * Long role names use abbreviations as the primary label.
 * `super_admin` and `owner` were legacy aliases — super_admin has been
 * consolidated into institute_admin (the tenant-layer super admin).
 * platform_owner remains the platform-layer super admin (separate).
 */
export const ROLE_LABELS = {
  // Tenant roles
  student: 'Student',
  alumni: 'Alumni',
  employer: 'Employer',
  placement_officer: 'Placement Officer',
  admin: 'Program Admin',
  institute_owner: 'Institute Owner',
  institute_admin: 'Institute Admin',
  // Platform roles — distinct labels, abbreviated where long
  platform_owner: 'Platform Owner',
  platform_admin: 'Platform Admin',
  customer_success_manager: 'CSM',
  account_manager: 'AM',
  implementation_officer: 'IO',
  platform_support: 'Platform Support',
};

/**
 * Short abbreviations for compact UI contexts (badges, chips, table cells).
 * Full labels are used in sidebar headers and dropdowns.
 */
export const ROLE_ABBREVIATIONS = {
  student: 'Student',
  alumni: 'Alumni',
  employer: 'Employer',
  placement_officer: 'PO',
  admin: 'PA',
  institute_owner: 'IO',
  institute_admin: 'IA',
  platform_owner: 'PO-P',
  platform_admin: 'PA-P',
  customer_success_manager: 'CSM',
  account_manager: 'AM',
  implementation_officer: 'IO',
  platform_support: 'PS',
};

/** Options used by tenant role selectors. Excludes platform roles. */
export const TENANT_ROLE_OPTIONS = TENANT_ROLES.map((value) => ({ label: ROLE_LABELS[value], value }));

/** Options used by platform role selectors. */
export const PLATFORM_ROLE_OPTIONS = PLATFORM_ROLES.map((value) => ({ label: ROLE_LABELS[value], value }));

/** Legacy-compatible options (registration dropdowns). Uses canonical values. */
export const ROLE_OPTIONS = [
  { label: 'Alumni', value: 'alumni' },
  { label: 'Student', value: 'student' },
  { label: 'Employer', value: 'employer' },
  { label: 'Program Admin', value: 'admin' },
  { label: 'Institute Owner', value: 'institute_owner' },
];

/**
 * Package-aware display label for the `admin` role.
 * The `admin` role is package-adaptive: on alumni_connect it's an Alumni Coordinator,
 * on placements it's a Placement Coordinator, on complete_campus it's a Program Admin.
 *
 * @param {string[]} activePackageKeys — array of package_key strings the tenant has
 * @returns {string} the display label for the admin role
 */
export function getAdminDisplayLabel(activePackageKeys = []) {
  if (activePackageKeys.includes('complete_campus')) return 'Program Admin';
  if (activePackageKeys.includes('placements')) return 'Placement Coordinator';
  if (activePackageKeys.includes('alumni_connect')) return 'Alumni Coordinator';
  return 'Program Admin';
}

/**
 * Package-aware display label for any role.
 * For the `admin` role, returns the package-adaptive label.
 * For all other roles, returns the static ROLE_LABELS value.
 *
 * @param {string} role — the canonical role key
 * @param {string[]} [activePackageKeys] — array of package_key strings (only used for admin role)
 * @returns {string} the display label
 */
export function getRoleDisplayLabel(role, activePackageKeys) {
  if (role === 'admin' && activePackageKeys) {
    return getAdminDisplayLabel(activePackageKeys);
  }
  return ROLE_LABELS[role] || role;
}

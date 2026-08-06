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
 * `super_admin` and `owner` are retained as legacy UI-only aliases for
 * backward compatibility but are NOT canonical roles.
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
  // Legacy UI-only aliases (not canonical — kept for backward compat)
  super_admin: 'Super Admin',
  owner: 'Owner',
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

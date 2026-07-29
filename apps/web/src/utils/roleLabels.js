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
  'viewer',
  'student',
  'alumni',
  'employer',
  'recruiter',
  'mentor',
  'faculty',
  'staff',
  'moderator',
  'placement_officer',
  'admin',
  'tenant_admin',
  'institute_owner',
];

/** Canonical platform roles. */
export const PLATFORM_ROLES = ['platform_owner', 'platform_admin', 'implementation_officer'];

/** All roles accepted by the runtime validators. */
export const ALL_ROLES = [...PLATFORM_ROLES, ...TENANT_ROLES];

/** UI labels for canonical roles. */
export const ROLE_LABELS = {
  viewer: 'Viewer',
  student: 'Student',
  alumni: 'Alumni',
  employer: 'Employer',
  recruiter: 'Recruiter',
  mentor: 'Mentor',
  faculty: 'Faculty',
  staff: 'Staff',
  moderator: 'Moderator',
  placement_officer: 'Placement Officer',
  admin: 'Program Admin',
  super_admin: 'Super Admin',
  institute_owner: 'Institute Owner',
  tenant_admin: 'Institute Admin',
  platform_owner: 'Platform Owner',
  platform_admin: 'Platform Admin',
  implementation_officer: 'Implementation Officer',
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
  // placement_officer is invite-only; explicitly excluded from public registration dropdowns
  { label: 'Placement Officer', value: 'placement_officer' },
];

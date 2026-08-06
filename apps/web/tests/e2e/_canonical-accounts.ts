/**
 * Canonical Stage 1 E2E Test Accounts — SSOT V2 Membership Model
 *
 * All E2E tests should use these accounts for Stage 1 execution.
 * New test accounts beyond this canonical set MUST use @forgecircle.in
 * so Resend email delivery logs remain inspectable.
 *
 * SSOT Update: These accounts are now described by canonical membership
 * records (tenant/platform membership + permissions) instead of a legacy
 * `profiles.role` column. The `role` property is retained only as a test
 * label and maps to the default active tenant membership for each account.
 */

/**
 * Canonical test password. NEVER hardcode a real password here.
 * Set CANONICAL_TEST_PASSWORD in your environment or .env.e2e (gitignored).
 */
export const CANONICAL_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || '';

export type MembershipSpec = {
  tenant_id: string;
  tenant_role: 'institute_admin' | 'institute_owner' | 'alumni' | 'student' | 'employer' | 'placement_officer';
  is_active: boolean;
  is_default: boolean;
};

export type PlatformMembershipSpec = {
  platform_role: 'platform_owner' | 'platform_admin';
  is_active: boolean;
};

export type CanonicalAccount = {
  email: string;
  /** Legacy UI role label. Use memberships for canonical auth state. */
  role: string;
  label: string;
  /** Canonical tenant membership. */
  tenant_memberships: MembershipSpec[];
  /** Canonical platform membership (for super-admin/platform accounts). */
  platform_memberships?: PlatformMembershipSpec[];
  /** Tenant entitlement package (for gated feature tests). */
  tenant_entitlements?: string[];
};

export const CANONICAL_ACCOUNTS: Record<string, CanonicalAccount> = {
  superAdmin: {
    email: 'ashwinproject2024@gmail.com',
    role: 'super_admin',
    label: 'Super Admin',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'institute_owner', is_active: true, is_default: true }],
    platform_memberships: [{ platform_role: 'platform_owner', is_active: true }],
    tenant_entitlements: ['core', 'jobs', 'events', 'groups', 'mentorship', 'placement', 'alumni_giving'],
  },
  alumni: {
    email: 'forgeash320@gmail.com',
    role: 'alumni',
    label: 'Alumni',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'alumni', is_active: true, is_default: true }],
    tenant_entitlements: ['core', 'directory', 'events', 'groups'],
  },
  employer: {
    email: 'forgeash83@gmail.com',
    role: 'employer',
    label: 'Employer',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'employer', is_active: true, is_default: true }],
    tenant_entitlements: ['core', 'jobs'],
  },
  student: {
    email: 'forgeashtech@gmail.com',
    role: 'student',
    label: 'Student',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'student', is_active: true, is_default: true }],
    tenant_entitlements: ['core', 'jobs', 'directory'],
  },
  alumniTwo: {
    email: 'forgeashtech924@gmail.com',
    role: 'alumni',
    label: 'Alumni Two',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'alumni', is_active: true, is_default: true }],
    tenant_entitlements: ['core', 'directory', 'events', 'groups'],
  },
  studentTwo: {
    email: 'forgeashtechnologies@gmail.com',
    role: 'student',
    label: 'Student Two',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'student', is_active: true, is_default: true }],
    tenant_entitlements: ['core', 'jobs', 'directory'],
  },
  alumniAdmin: {
    email: 'rashwin.kumar0120@gmail.com',
    role: 'admin',
    label: 'Alumni three - Admin',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'institute_admin', is_active: true, is_default: true }],
    tenant_entitlements: ['core', 'jobs', 'events', 'groups', 'mentorship', 'placement', 'alumni_giving'],
  },
  placementOfficer: {
    email: 'placement.officer@forgecircle.in',
    role: 'placement_officer',
    label: 'Placement Officer',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'placement_officer', is_active: true, is_default: true }],
    tenant_entitlements: ['core', 'jobs', 'placement'],
  },
  alumniPending: {
    email: 'alumni.pending@forgecircle.in',
    role: 'alumni',
    label: 'Alumni Pending',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'alumni', is_active: false, is_default: true }],
    tenant_entitlements: ['core'],
  },
  alumniRejected: {
    email: 'alumni.rejected@forgecircle.in',
    role: 'alumni',
    label: 'Alumni Rejected',
    tenant_memberships: [{ tenant_id: 'canary-tenant', tenant_role: 'alumni', is_active: true, is_default: true }],
    tenant_entitlements: ['core'],
  },
};

/** Resend-configured domain for additional test accounts */
export const RESEND_TEST_DOMAIN = 'forgecircle.in';

/** Helper to build a test email on the Resend-configured domain */
export function testEmail(localPart: string): string {
  return `${localPart}@${RESEND_TEST_DOMAIN}`;
}

export type CanonicalAccountKey = keyof typeof CANONICAL_ACCOUNTS;

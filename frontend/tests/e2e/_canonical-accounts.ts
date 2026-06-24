/**
 * Canonical Stage 1 E2E Test Accounts
 *
 * All E2E tests should use these accounts for Stage 1 execution.
 * New test accounts beyond this canonical set MUST use @forgecircle.in
 * so Resend email delivery logs remain inspectable.
 */

/**
 * Canonical test password. NEVER hardcode a real password here.
 * Set CANONICAL_TEST_PASSWORD in your environment or .env.e2e (gitignored).
 */
export const CANONICAL_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || '';

export const CANONICAL_ACCOUNTS = {
  superAdmin:  { email: 'ashwinproject2024@gmail.com',      role: 'super_admin', label: 'Super Admin' },
  alumni:      { email: 'forgeash320@gmail.com',            role: 'alumni',      label: 'Alumni' },
  employer:    { email: 'forgeash83@gmail.com',             role: 'employer',    label: 'Employer' },
  student:     { email: 'forgeashtech@gmail.com',           role: 'student',     label: 'Student' },
  alumniTwo:   { email: 'forgeashtech924@gmail.com',        role: 'alumni',      label: 'Alumni Two' },
  studentTwo:  { email: 'forgeashtechnologies@gmail.com',   role: 'student',     label: 'Student Two' },
  alumniAdmin: { email: 'rashwin.kumar0120@gmail.com',      role: 'admin',       label: 'Alumni three - Admin' },
  placementOfficer: { email: 'placement.officer@forgecircle.in', role: 'placement_officer', label: 'Placement Officer' },
  alumniPending: { email: 'alumni.pending@forgecircle.in',   role: 'alumni',      label: 'Alumni Pending' },
  alumniRejected: { email: 'alumni.rejected@forgecircle.in',  role: 'alumni',      label: 'Alumni Rejected' },
} as const;

/** Resend-configured domain for additional test accounts */
export const RESEND_TEST_DOMAIN = 'forgecircle.in';

/** Helper to build a test email on the Resend-configured domain */
export function testEmail(localPart: string): string {
  return `${localPart}@${RESEND_TEST_DOMAIN}`;
}

export type CanonicalAccountKey = keyof typeof CANONICAL_ACCOUNTS;

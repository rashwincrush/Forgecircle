export interface TestUser {
  email: string;
  password: string;
  role: string;
  displayName?: string;
}

function requireEnv(key: string, fallback?: string): string {
  const val = process.env[key] ?? fallback;
  if (!val) {
    throw new Error(
      `[E2E] Required environment variable "${key}" is missing. ` +
        `Copy .env.e2e.example to .env.e2e and fill in the values.`
    );
  }
  return val;
}

export function getTestUsers() {
  return {
    student: {
      email: requireEnv('E2E_STUDENT_EMAIL'),
      password: requireEnv('E2E_STUDENT_PASSWORD'),
      role: 'student',
      displayName: 'E2E Student',
    } satisfies TestUser,

    alumni: {
      email: requireEnv('E2E_ALUMNI_EMAIL'),
      password: requireEnv('E2E_ALUMNI_PASSWORD'),
      role: 'alumni',
      displayName: 'E2E Alumni',
    } satisfies TestUser,

    employer: {
      email: requireEnv('E2E_EMPLOYER_EMAIL'),
      password: requireEnv('E2E_EMPLOYER_PASSWORD'),
      role: 'employer',
      displayName: 'E2E Employer',
    } satisfies TestUser,

    admin: {
      email: requireEnv('E2E_ADMIN_EMAIL'),
      password: requireEnv('E2E_ADMIN_PASSWORD'),
      role: 'admin',
      displayName: 'E2E Admin',
    } satisfies TestUser,

    super_admin: {
      email: requireEnv('E2E_SUPER_ADMIN_EMAIL', 'e2e.superadmin@forgecircle.test'),
      password: requireEnv('E2E_SUPER_ADMIN_PASSWORD', 'E2E_SuperAdminPass123!'),
      role: 'super_admin',
      displayName: 'E2E Super Admin',
    } satisfies TestUser,

    pending: {
      email: requireEnv('E2E_PENDING_EMAIL', 'e2e.pending@forgecircle.test'),
      password: requireEnv('E2E_PENDING_PASSWORD', 'E2E_PendingPass123!'),
      role: 'pending',
      displayName: 'E2E Pending User',
    } satisfies TestUser,

    rejected: {
      email: requireEnv('E2E_REJECTED_EMAIL', 'e2e.rejected@forgecircle.test'),
      password: requireEnv('E2E_REJECTED_PASSWORD', 'E2E_RejectedPass123!'),
      role: 'rejected',
      displayName: 'E2E Rejected User',
    } satisfies TestUser,
  };
}

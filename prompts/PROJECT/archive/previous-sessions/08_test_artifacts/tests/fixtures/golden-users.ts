import { TestUser } from './users';

/**
 * Golden Test Users
 * 
 * These users are created by the SQL seed scripts in scripts/seed_golden_test_users.sql
 * They are used for E2E testing and smoke tests.
 * 
 * Run ID: e2e_20260605_golden_001
 * Password: SecureTest123!@ (for all users)
 */

export function getGoldenTestUsers() {
  return {
    superAdmin: {
      email: 'superadmin.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'super_admin',
      displayName: 'Super Admin Test',
    } satisfies TestUser,

    admin: {
      email: 'admin.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'admin',
      displayName: 'Admin Test',
    } satisfies TestUser,

    alumniMentor1: {
      email: 'alumni.mentor1.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'alumni',
      displayName: 'Alumni Mentor 1',
    } satisfies TestUser,

    alumniMentor2: {
      email: 'alumni.mentor2.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'alumni',
      displayName: 'Alumni Mentor 2',
    } satisfies TestUser,

    studentApproved: {
      email: 'student.approved.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'student',
      displayName: 'Student Approved',
    } satisfies TestUser,

    studentPending: {
      email: 'student.pending.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'student',
      displayName: 'Student Pending',
    } satisfies TestUser,

    studentUnverified: {
      email: 'student.unverified.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'student',
      displayName: 'Student Unverified',
    } satisfies TestUser,

    employerVerified: {
      email: 'employer.verified.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'employer',
      displayName: 'Employer Verified',
    } satisfies TestUser,

    employerUnverified: {
      email: 'employer.unverified.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'employer',
      displayName: 'Employer Unverified',
    } satisfies TestUser,

    studentAdditional: {
      email: 'student.additional.e2e.20260605@alumni-test.local',
      password: 'SecureTest123!@',
      role: 'student',
      displayName: 'Student Additional',
    } satisfies TestUser,
  };
}

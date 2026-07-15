/**
 * Alumni Referral — DB-level duplicate prevention unit tests
 * FADOS V4 — @DatabaseRLS + @SecurityAudit
 * Date: 2026-07-16
 *
 * P1-2: Verifies that createAlumniReferral handles duplicate insert errors
 * (PostgreSQL unique_violation code 23505) gracefully when the DB-level
 * unique index (uq_alumni_referrals_job_referrer_applicant) rejects a
 * concurrent duplicate insert.
 *
 * Also verifies the success path and the app-level duplicate skip path.
 */

import { createAlumniReferral } from '../jobs';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: {
      getUser: jest.fn(),
    },
    from: jest.fn(),
    rpc: jest.fn(),
  },
}));

jest.mock('../../utils/clientRateLimiter', () => ({
  checkRateLimit: () => ({ allowed: true, retryAfterMs: 0 }),
  rateLimitKey: () => 'rl-key',
}));

jest.mock('../apiHelpers', () => ({
  withErrorHandler: (fn) => async (...args) => {
    try {
      const data = await fn(...args);
      return { data, error: null };
    } catch (error) {
      return {
        data: null,
        error: {
          message: String(error?.message || error),
          code: error?.code || 'INTERNAL_ERROR',
        },
      };
    }
  },
}));

beforeEach(() => {
  jest.clearAllMocks();
  supabase.auth.getUser.mockResolvedValue({
    data: { user: { id: 'alumni-1' } },
  });
});

describe('createAlumniReferral — P1-2 DB-level duplicate prevention', () => {
  // Helper: build the chain of mocks for a single-test scenario
  function buildFromMocks({ existingReferrals = [], insertError = null } = {}) {
    const jobsFrom = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          single: jest.fn().mockResolvedValue({
            data: { id: 'job-1', title: 'Dev', company_name: 'Acme' },
            error: null,
          }),
        })),
      })),
    };

    const referralSelectChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          eq: jest.fn(() => ({
            in: jest.fn().mockResolvedValue({ data: existingReferrals, error: null }),
          })),
        })),
      })),
    };
    const referralFrom = {
      select: referralSelectChain.select,
      insert: jest.fn().mockResolvedValue({ error: insertError }),
    };

    supabase.from.mockImplementation((table) => {
      if (table === 'jobs') return jobsFrom;
      if (table === 'alumni_referrals') return referralFrom;
      return { select: jest.fn(), insert: jest.fn() };
    });

    return { referralFrom };
  }

  function mockRpcWithProfiles(profiles) {
    supabase.rpc.mockImplementation((fnName) => {
      if (fnName === 'lookup_profiles_by_email') {
        return Promise.resolve({ data: profiles, error: null });
      }
      if (fnName === 'notify_user') {
        return Promise.resolve({ data: 'notif-id', error: null });
      }
      return Promise.resolve({ data: null, error: null });
    });
  }

  // -------------------------------------------------------------------------
  // Duplicate handling: DB-level unique violation (code 23505)
  // -------------------------------------------------------------------------
  it('handles DB unique constraint violation (23505) gracefully on insert', async () => {
    const profiles = [{ id: 'student-1', email: 's1@test.com', full_name: 'Student One' }];
    mockRpcWithProfiles(profiles);

    // App-level check passes (no existing referrals found), but the DB-level
    // unique index rejects the insert because a concurrent request already
    // created the same referral. This is the TOCTOU race P1-2 fixes.
    const { referralFrom } = buildFromMocks({
      existingReferrals: [],
      insertError: {
        message: 'duplicate key value violates unique constraint "uq_alumni_referrals_job_referrer_applicant"',
        code: '23505',
      },
    });

    const result = await createAlumniReferral('job-1', ['s1@test.com'], 'Good luck!');

    // Function should return an error envelope, not throw unhandled
    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.code).toBe('23505');
    expect(result.error.message).toContain('duplicate key value');

    // Verify the insert was attempted (the app-level check passed)
    expect(referralFrom.insert).toHaveBeenCalledTimes(1);
  });

  // -------------------------------------------------------------------------
  // Duplicate handling: app-level skip (existing referrals found)
  // -------------------------------------------------------------------------
  it('skips students who already have referrals and returns skippedCount', async () => {
    const profiles = [
      { id: 'student-1', email: 's1@test.com', full_name: 'Student One' },
      { id: 'student-2', email: 's2@test.com', full_name: 'Student Two' },
    ];
    mockRpcWithProfiles(profiles);

    // student-1 already referred — app-level check catches it
    const { referralFrom } = buildFromMocks({
      existingReferrals: [{ applicant_id: 'student-1' }],
      insertError: null,
    });

    const result = await createAlumniReferral('job-1', ['s1@test.com', 's2@test.com']);

    // Only student-2 should be referred (student-1 skipped)
    expect(result.data).toEqual({ referredCount: 1, skippedCount: 1 });
    expect(result.error).toBeNull();

    // Insert should only contain student-2
    const insertArg = referralFrom.insert.mock.calls[0][0];
    expect(insertArg).toHaveLength(1);
    expect(insertArg[0].applicant_id).toBe('student-2');
  });

  it('returns referredCount=0 when all students already referred', async () => {
    const profiles = [{ id: 'student-1', email: 's1@test.com', full_name: 'Student One' }];
    mockRpcWithProfiles(profiles);

    buildFromMocks({
      existingReferrals: [{ applicant_id: 'student-1' }],
      insertError: null,
    });

    const result = await createAlumniReferral('job-1', ['s1@test.com']);

    expect(result.data).toEqual({
      referredCount: 0,
      skippedCount: 1,
      message: 'All students have already been referred to this job.',
    });
    expect(result.error).toBeNull();
  });

  // -------------------------------------------------------------------------
  // Success path
  // -------------------------------------------------------------------------
  it('successfully refers new students and sends notifications', async () => {
    const profiles = [
      { id: 'student-1', email: 's1@test.com', full_name: 'Student One' },
      { id: 'student-2', email: 's2@test.com', full_name: 'Student Two' },
    ];
    mockRpcWithProfiles(profiles);

    const { referralFrom } = buildFromMocks({
      existingReferrals: [],
      insertError: null,
    });

    const result = await createAlumniReferral('job-1', ['s1@test.com', 's2@test.com'], 'Note');

    expect(result.data).toEqual({ referredCount: 2, skippedCount: 0 });
    expect(result.error).toBeNull();

    // Verify insert was called with both students
    const insertArg = referralFrom.insert.mock.calls[0][0];
    expect(insertArg).toHaveLength(2);
    expect(insertArg[0]).toMatchObject({
      job_id: 'job-1',
      shared_by_profile_id: 'alumni-1',
      applicant_id: 'student-1',
      outcome_status: 'pending',
    });
    expect(insertArg[1]).toMatchObject({
      job_id: 'job-1',
      shared_by_profile_id: 'alumni-1',
      applicant_id: 'student-2',
      outcome_status: 'pending',
    });

    // Verify notify_user RPC was called for each student
    const notifCalls = supabase.rpc.mock.calls.filter((c) => c[0] === 'notify_user');
    expect(notifCalls).toHaveLength(2);
  });
});

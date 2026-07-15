/**
 * Jobs API — Unit Tests for alumni referral notification path
 * FADOS V4 — @QAEngineer + @SecurityAudit + @DatabaseRLS
 * Date: 2026-07-15
 *
 * Verifies that createAlumniReferral uses the notify_user RPC (SECURITY DEFINER)
 * instead of direct notifications.insert (which is RLS-blocked for cross-user inserts).
 *
 * Updated 2026-07-15 (FC-016 P1-3): Fixed stale mocks — code now uses
 * lookup_profiles_by_email RPC (P0 CLS fix) instead of from('profiles').select().in().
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
      return { data: null, error: { message: String(error?.message || error), code: 'INTERNAL_ERROR' } };
    }
  },
}));

beforeEach(() => {
  jest.clearAllMocks();
  supabase.auth.getUser.mockResolvedValue({
    data: { user: { id: 'alumni-1' } },
  });
});

describe('createAlumniReferral — notify_user RPC path', () => {
  it('uses notify_user RPC (not direct notifications.insert) for cross-user notifications', async () => {
    // jobs lookup: from('jobs').select(...).eq('id', jobId).single() → promise
    const jobResult = { data: { id: 'job-1', title: 'Dev', company_name: 'Acme' }, error: null };
    const jobsFrom = {
      select: jest.fn(() => ({ eq: jest.fn(() => ({ single: jest.fn().mockResolvedValue(jobResult) })) })),
    };

    // alumni_referrals: from('alumni_referrals').select(...).eq(...).eq(...).in(...) → promise
    // AND from('alumni_referrals').insert(...) → promise
    // FC-019 P1: duplicate prevention query returns empty (no existing referrals)
    const referralSelectChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          eq: jest.fn(() => ({
            in: jest.fn().mockResolvedValue({ data: [], error: null }),
          })),
        })),
      })),
    };
    const referralFrom = {
      select: referralSelectChain.select,
      insert: jest.fn().mockResolvedValue({ error: null }),
    };

    supabase.from.mockImplementation((table) => {
      if (table === 'jobs') return jobsFrom;
      if (table === 'alumni_referrals') return referralFrom;
      return { select: jest.fn(), insert: jest.fn() };
    });

    // RPC mock: handle both lookup_profiles_by_email and notify_user
    const profilesData = [
      { id: 'student-1', email: 's1@test.com', full_name: 'Student One' },
      { id: 'student-2', email: 's2@test.com', full_name: 'Student Two' },
    ];
    supabase.rpc.mockImplementation((fnName) => {
      if (fnName === 'lookup_profiles_by_email') {
        return Promise.resolve({ data: profilesData, error: null });
      }
      if (fnName === 'notify_user') {
        return Promise.resolve({ data: 'notif-id', error: null });
      }
      return Promise.resolve({ data: null, error: null });
    });

    const result = await createAlumniReferral('job-1', ['s1@test.com', 's2@test.com'], 'Good luck!');

    expect(result.data).toEqual({ referredCount: 2, skippedCount: 0 });
    expect(result.error).toBeNull();

    // Verify lookup_profiles_by_email RPC was called (not from('profiles').select().in())
    const lookupCalls = supabase.rpc.mock.calls.filter((c) => c[0] === 'lookup_profiles_by_email');
    expect(lookupCalls).toHaveLength(1);
    expect(lookupCalls[0][1]).toEqual({ p_emails: ['s1@test.com', 's2@test.com'] });

    // Verify notify_user RPC was called (not notifications.insert)
    const rpcCalls = supabase.rpc.mock.calls.filter((c) => c[0] === 'notify_user');
    expect(rpcCalls).toHaveLength(2);

    // Verify each call has the correct parameters
    expect(rpcCalls[0][1]).toMatchObject({
      p_recipient_id: 'student-1',
      p_type: 'alumni_referral',
      p_title: 'New Job Referral',
    });
    expect(rpcCalls[1][1]).toMatchObject({
      p_recipient_id: 'student-2',
      p_type: 'alumni_referral',
      p_title: 'New Job Referral',
    });

    // Verify link is an internal path (not a full URL with origin — chk_notifications_link_internal_only)
    expect(rpcCalls[0][1].p_link).toMatch(/^\//);
    expect(rpcCalls[0][1].p_link).toBe('/jobs/job-1');

    // Verify notifications table was NOT used for inserts
    const notifFromCalls = supabase.from.mock.calls.filter((c) => c[0] === 'notifications');
    expect(notifFromCalls).toHaveLength(0);

    // Verify profiles table was NOT queried directly (uses RPC instead)
    const profilesFromCalls = supabase.from.mock.calls.filter((c) => c[0] === 'profiles');
    expect(profilesFromCalls).toHaveLength(0);
  });

  it('throws if notify_user RPC returns an error', async () => {
    const jobResult = { data: { id: 'job-1', title: 'Dev' }, error: null };
    const jobsFrom = {
      select: jest.fn(() => ({ eq: jest.fn(() => ({ single: jest.fn().mockResolvedValue(jobResult) })) })),
    };
    // FC-019 P1: duplicate prevention query returns empty (no existing referrals)
    const referralSelectChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          eq: jest.fn(() => ({
            in: jest.fn().mockResolvedValue({ data: [], error: null }),
          })),
        })),
      })),
    };
    const referralFrom = {
      select: referralSelectChain.select,
      insert: jest.fn().mockResolvedValue({ error: null }),
    };

    supabase.from.mockImplementation((table) => {
      if (table === 'jobs') return jobsFrom;
      if (table === 'alumni_referrals') return referralFrom;
      return { select: jest.fn(), insert: jest.fn() };
    });

    supabase.rpc.mockImplementation((fnName) => {
      if (fnName === 'lookup_profiles_by_email') {
        return Promise.resolve({ data: [{ id: 'student-1', email: 's1@test.com', full_name: 'Student One' }], error: null });
      }
      if (fnName === 'notify_user') {
        return Promise.resolve({ data: null, error: { message: 'CHECK constraint violated' } });
      }
      return Promise.resolve({ data: null, error: null });
    });

    const result = await createAlumniReferral('job-1', ['s1@test.com']);
    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('CHECK constraint violated');
  });

  it('returns error if no matching student profiles found', async () => {
    supabase.rpc.mockImplementation((fnName) => {
      if (fnName === 'lookup_profiles_by_email') {
        return Promise.resolve({ data: [], error: null });
      }
      return Promise.resolve({ data: null, error: null });
    });
    supabase.from.mockReturnValue({ select: jest.fn(), insert: jest.fn() });

    const result = await createAlumniReferral('job-1', ['nonexistent@test.com']);
    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('No matching student profiles');
  });

  it('returns error if lookup_profiles_by_email RPC returns an error', async () => {
    supabase.rpc.mockImplementation((fnName) => {
      if (fnName === 'lookup_profiles_by_email') {
        return Promise.resolve({ data: null, error: { message: 'Permission denied' } });
      }
      return Promise.resolve({ data: null, error: null });
    });
    supabase.from.mockReturnValue({ select: jest.fn(), insert: jest.fn() });

    const result = await createAlumniReferral('job-1', ['s1@test.com']);
    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Permission denied');
  });

  it('throws if jobId is missing', async () => {
    const result = await createAlumniReferral('', ['s1@test.com']);
    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('jobId required');
  });

  it('throws if no student emails provided', async () => {
    const result = await createAlumniReferral('job-1', []);
    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('At least one student email');
  });

  it('throws if user is not logged in', async () => {
    supabase.auth.getUser.mockResolvedValue({ data: { user: null } });

    const result = await createAlumniReferral('job-1', ['s1@test.com']);
    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('logged in');
  });
});

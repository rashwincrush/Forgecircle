/**
 * Groups API — Unit Tests
 * P0-3 — @QAEngineer
 *
 * Verifies that createGroup, fetchGroups, joinGroup, and fetchGroup call the
 * correct RPC/table, return data on success, and handle errors.
 *
 * NOTE: groups.js uses withErrorHandler for createGroup/fetchGroups/joinGroup
 * (returns {data, error} envelope). fetchGroup is a plain async function that
 * throws on error.
 */

import {
  createGroup,
  fetchGroups,
  joinGroup,
  fetchGroup,
} from '../groups';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: {
      getUser: jest.fn(),
    },
    from: jest.fn(),
    rpc: jest.fn(),
  },
  ensureValidSession: jest.fn().mockResolvedValue(undefined),
  guardEmployers: jest.fn().mockResolvedValue(undefined),
}));

jest.mock('../apiHelpers', () => ({
  withErrorHandler: (fn) => async (...args) => {
    try {
      const data = await fn(...args);
      return { data, error: null };
    } catch (error) {
      return { data: null, error: { message: String(error?.message || error), code: error?.code || 'INTERNAL_ERROR' } };
    }
  },
}));

// withRetry: pass-through so we can test the underlying supabase calls directly
jest.mock('../../utils/withRetry', () => ({
  withRetry: (fn) => fn(),
}));

jest.mock('../../utils/clientRateLimiter', () => ({
  checkRateLimit: () => ({ allowed: true, retryAfterMs: 0 }),
  rateLimitKey: () => 'rl-key',
}));

jest.mock('../../utils/sanitize', () => ({
  sanitizeText: (v) => v,
}));

jest.mock('../../utils/logger', () => ({
  __esModule: true,
  default: { warn: jest.fn(), error: jest.fn(), info: jest.fn() },
}));

beforeEach(() => {
  jest.clearAllMocks();
  supabase.auth.getUser.mockResolvedValue({
    data: { user: { id: 'user-1' } },
  });
});

// ---------------------------------------------------------------------------
// createGroup
// ---------------------------------------------------------------------------

describe('createGroup', () => {
  it('calls create_group_and_add_admin RPC and returns group id on success', async () => {
    supabase.rpc.mockResolvedValue({ data: 'group-uuid-1', error: null });

    const result = await createGroup({
      name: 'Alumni Network',
      description: 'A group for alumni',
      isPrivate: false,
      tags: ['networking', 'careers'],
    });

    expect(result.data).toBe('group-uuid-1');
    expect(result.error).toBeNull();
    expect(supabase.rpc).toHaveBeenCalledWith(
      'create_group_and_add_admin',
      expect.objectContaining({
        group_name: 'Alumni Network',
        group_description: 'A group for alumni',
        group_is_private: false,
        group_tags: ['networking', 'careers'],
      })
    );
  });

  it('returns error envelope when RPC fails', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Group name already exists' },
    });

    const result = await createGroup({ name: 'Duplicate' });

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Group name already exists');
  });
});

// ---------------------------------------------------------------------------
// fetchGroups
// ---------------------------------------------------------------------------

describe('fetchGroups', () => {
  it('queries groups table and returns data on success', async () => {
    const mockGroups = [
      { id: 'grp-1', name: 'Group A', is_private: false },
      { id: 'grp-2', name: 'Group B', is_private: true },
    ];
    const chain = {
      select: jest.fn(() => ({
        order: jest.fn().mockResolvedValue({ data: mockGroups, error: null }),
      })),
    };
    supabase.from.mockReturnValue(chain);

    const result = await fetchGroups();

    expect(result.data).toEqual(mockGroups);
    expect(result.error).toBeNull();
    expect(supabase.from).toHaveBeenCalledWith('groups');
  });

  it('returns error envelope when query fails', async () => {
    const chain = {
      select: jest.fn(() => ({
        order: jest.fn().mockResolvedValue({ data: null, error: { message: 'RLS denied' } }),
      })),
    };
    supabase.from.mockReturnValue(chain);

    const result = await fetchGroups();

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('RLS denied');
  });
});

// ---------------------------------------------------------------------------
// joinGroup
// ---------------------------------------------------------------------------

describe('joinGroup', () => {
  it('calls join_group RPC and returns membership state on success', async () => {
    supabase.rpc.mockResolvedValue({ data: 'active', error: null });

    const result = await joinGroup('grp-1');

    expect(result.data).toBe('active');
    expect(result.error).toBeNull();
    expect(supabase.rpc).toHaveBeenCalledWith('join_group', { p_group_id: 'grp-1' });
  });

  it('returns "pending" for private group join requests', async () => {
    supabase.rpc.mockResolvedValue({ data: 'pending', error: null });

    const result = await joinGroup('grp-private');

    expect(result.data).toBe('pending');
    expect(result.error).toBeNull();
  });

  it('returns error envelope when RPC fails', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Group is archived' },
    });

    const result = await joinGroup('grp-archived');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Group is archived');
  });
});

// ---------------------------------------------------------------------------
// fetchGroup
// ---------------------------------------------------------------------------

describe('fetchGroup', () => {
  it('fetches group + membership and returns both on success', async () => {
    const groupData = { id: 'grp-1', name: 'Group A', is_private: false };
    const membershipData = { role: 'member', status: 'active' };

    const groupChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          single: jest.fn().mockResolvedValue({ data: groupData, error: null }),
        })),
      })),
    };
    const memberChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          eq: jest.fn(() => ({
            maybeSingle: jest.fn().mockResolvedValue({ data: membershipData, error: null }),
          })),
        })),
      })),
    };

    supabase.from.mockImplementation((table) => {
      if (table === 'groups') return groupChain;
      if (table === 'group_members') return memberChain;
      return { select: jest.fn() };
    });

    const result = await fetchGroup('grp-1', 'user-1');

    expect(result.group).toEqual(groupData);
    expect(result.myMembership).toEqual(membershipData);
  });

  it('throws when the group query returns an error', async () => {
    const groupChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          single: jest.fn().mockResolvedValue({ data: null, error: { message: 'Not found' } }),
        })),
      })),
    };
    const memberChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          eq: jest.fn(() => ({
            maybeSingle: jest.fn().mockResolvedValue({ data: null, error: null }),
          })),
        })),
      })),
    };

    supabase.from.mockImplementation((table) => {
      if (table === 'groups') return groupChain;
      if (table === 'group_members') return memberChain;
      return { select: jest.fn() };
    });

    try {
      await fetchGroup('grp-1', 'user-1');
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Not found');
    }
  });

  it('returns null membership when userId is not provided', async () => {
    const groupData = { id: 'grp-1', name: 'Group A' };
    const groupChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          single: jest.fn().mockResolvedValue({ data: groupData, error: null }),
        })),
      })),
    };

    supabase.from.mockImplementation(() => groupChain);

    const result = await fetchGroup('grp-1', null);

    expect(result.group).toEqual(groupData);
    expect(result.myMembership).toBeNull();
  });
});

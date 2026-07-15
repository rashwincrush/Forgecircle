/**
 * Events API — Unit Tests
 * P0-3 — @QAEngineer
 *
 * Verifies that event-group linking functions call the correct Supabase
 * tables, return data on success, and handle errors via withErrorHandler.
 *
 * NOTE: events.js exports linkGroupToEvent, unlinkGroupFromEvent,
 * getEventGroups, getAvailableGroupsForEvent (not createEvent/fetchEvents).
 */

import {
  linkGroupToEvent,
  unlinkGroupFromEvent,
  getEventGroups,
  getAvailableGroupsForEvent,
} from '../events';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: {
      getUser: jest.fn(),
    },
    from: jest.fn(),
  },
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
    data: { user: { id: 'user-1' } },
  });
});

// ---------------------------------------------------------------------------
// linkGroupToEvent
// ---------------------------------------------------------------------------

describe('linkGroupToEvent', () => {
  it('inserts into event_groups table and returns data on success', async () => {
    const mockRow = { id: 'eg-1', event_id: 'evt-1', group_id: 'grp-1', created_at: '2026-01-01' };
    const chain = {
      insert: jest.fn(() => ({
        select: jest.fn(() => ({
          single: jest.fn().mockResolvedValue({ data: mockRow, error: null }),
        })),
      })),
    };
    supabase.from.mockReturnValue(chain);

    const result = await linkGroupToEvent('evt-1', 'grp-1');

    expect(result.data).toEqual(mockRow);
    expect(result.error).toBeNull();
    expect(supabase.from).toHaveBeenCalledWith('event_groups');
    expect(chain.insert).toHaveBeenCalledWith(
      expect.objectContaining({
        event_id: 'evt-1',
        group_id: 'grp-1',
        created_by: 'user-1',
      })
    );
  });

  it('returns error envelope when insert fails', async () => {
    const chain = {
      insert: jest.fn(() => ({
        select: jest.fn(() => ({
          single: jest.fn().mockResolvedValue({ data: null, error: { message: 'Duplicate link' } }),
        })),
      })),
    };
    supabase.from.mockReturnValue(chain);

    const result = await linkGroupToEvent('evt-1', 'grp-1');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Duplicate link');
  });

  it('returns error when eventId is missing', async () => {
    const result = await linkGroupToEvent('', 'grp-1');
    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('eventId required');
  });
});

// ---------------------------------------------------------------------------
// unlinkGroupFromEvent
// ---------------------------------------------------------------------------

describe('unlinkGroupFromEvent', () => {
  it('deletes from event_groups table and returns null data on success', async () => {
    const chain = {
      delete: jest.fn(() => ({
        eq: jest.fn(() => ({
          eq: jest.fn().mockResolvedValue({ error: null }),
        })),
      })),
    };
    supabase.from.mockReturnValue(chain);

    const result = await unlinkGroupFromEvent('evt-1', 'grp-1');

    expect(result.data).toBeNull();
    expect(result.error).toBeNull();
    expect(supabase.from).toHaveBeenCalledWith('event_groups');
  });

  it('returns error when delete fails', async () => {
    const chain = {
      delete: jest.fn(() => ({
        eq: jest.fn(() => ({
          eq: jest.fn().mockResolvedValue({ error: { message: 'RLS blocked' } }),
        })),
      })),
    };
    supabase.from.mockReturnValue(chain);

    const result = await unlinkGroupFromEvent('evt-1', 'grp-1');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('RLS blocked');
  });
});

// ---------------------------------------------------------------------------
// getEventGroups
// ---------------------------------------------------------------------------

describe('getEventGroups', () => {
  it('fetches linked groups from event_groups table and returns data', async () => {
    const groupsData = [
      { id: 'eg-1', event_id: 'evt-1', group_id: 'grp-1', created_at: '2026-01-01', group: { id: 'grp-1', name: 'Alumni Group' } },
    ];
    const eventGroupsChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          order: jest.fn().mockResolvedValue({ data: groupsData, error: null }),
        })),
      })),
    };
    // member counts query
    const memberCountsChain = {
      select: jest.fn(() => ({
        in: jest.fn(() => ({
          eq: jest.fn().mockResolvedValue({ data: [{ group_id: 'grp-1' }], error: null }),
        })),
      })),
    };

    supabase.from.mockImplementation((table) => {
      if (table === 'event_groups') return eventGroupsChain;
      if (table === 'group_memberships') return memberCountsChain;
      return { select: jest.fn() };
    });

    const result = await getEventGroups('evt-1');

    expect(result.data).toHaveLength(1);
    expect(result.data[0].group_id).toBe('grp-1');
    expect(result.data[0].memberCount).toBe(1);
    expect(result.error).toBeNull();
  });

  it('returns error when the query fails', async () => {
    const eventGroupsChain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          order: jest.fn().mockResolvedValue({ data: null, error: { message: 'Permission denied' } }),
        })),
      })),
    };
    supabase.from.mockImplementation(() => eventGroupsChain);

    const result = await getEventGroups('evt-1');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Permission denied');
  });
});

// ---------------------------------------------------------------------------
// getAvailableGroupsForEvent
// ---------------------------------------------------------------------------

describe('getAvailableGroupsForEvent', () => {
  it('fetches groups and filters out already-linked ones', async () => {
    const allGroups = [
      { id: 'grp-1', name: 'Group A' },
      { id: 'grp-2', name: 'Group B' },
    ];
    const linkedGroups = [{ group_id: 'grp-1' }];

    const groupsChain = {
      select: jest.fn(() => ({
        order: jest.fn().mockResolvedValue({ data: allGroups, error: null }),
      })),
    };
    const linkedChain = {
      select: jest.fn(() => ({
        eq: jest.fn().mockResolvedValue({ data: linkedGroups, error: null }),
      })),
    };
    const memberCountsChain = {
      select: jest.fn(() => ({
        in: jest.fn(() => ({
          eq: jest.fn().mockResolvedValue({ data: [], error: null }),
        })),
      })),
    };

    supabase.from.mockImplementation((table) => {
      if (table === 'groups') return groupsChain;
      if (table === 'event_groups') return linkedChain;
      if (table === 'group_memberships') return memberCountsChain;
      return { select: jest.fn() };
    });

    const result = await getAvailableGroupsForEvent('evt-1');

    expect(result.data).toHaveLength(1);
    // grp-1 is already linked, so only grp-2 should be available
    expect(result.data[0].id).toBe('grp-2');
    expect(result.error).toBeNull();
  });

  it('returns error when groups query fails', async () => {
    const groupsChain = {
      select: jest.fn(() => ({
        order: jest.fn().mockResolvedValue({ data: null, error: { message: 'Fetch failed' } }),
      })),
    };
    supabase.from.mockImplementation(() => groupsChain);

    const result = await getAvailableGroupsForEvent('evt-1');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Fetch failed');
  });
});

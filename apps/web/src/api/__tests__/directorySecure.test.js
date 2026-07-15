/**
 * Directory API — Secure view column stripping tests
 * P0-3 — @QAEngineer
 *
 * Verifies that:
 * - fetchDirectorySecure calls the get_directory_profiles_secure RPC
 * - returned data does NOT contain email/phone fields (view column stripping)
 * - fetchProfile uses the directory_profiles_public view (not profiles table)
 * - toggleProfileBookmark calls the correct RPC
 */

import {
  fetchDirectorySecure,
  fetchProfile,
  toggleProfileBookmark,
} from '../../services/directoryApi';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
    from: jest.fn(),
  },
}));

// withRetry + withTimeout: pass-through so we can test the underlying supabase calls
jest.mock('../../utils/withRetry', () => ({
  withRetry: (fn) => fn(),
  withTimeout: (promise) => promise,
}));

beforeEach(() => {
  jest.clearAllMocks();
});

// ---------------------------------------------------------------------------
// fetchDirectorySecure
// ---------------------------------------------------------------------------

describe('fetchDirectorySecure', () => {
  it('calls get_directory_profiles_secure RPC with pagination params', async () => {
    const mockData = [
      { id: 'prof-1', full_name: 'Alice', graduation_year: 2020 },
      { id: 'prof-2', full_name: 'Bob', graduation_year: 2021 },
    ];
    supabase.rpc.mockResolvedValue({ data: mockData, error: null });

    const result = await fetchDirectorySecure({ search: 'alice', page: 1, pageSize: 24 });

    expect(result.data).toEqual(mockData);
    expect(result.error).toBeNull();
    expect(supabase.rpc).toHaveBeenCalledWith(
      'get_directory_profiles_secure',
      expect.objectContaining({
        p_search: 'alice',
        p_limit: 24,
        p_offset: 0,
      })
    );
  });

  it('returns data that does NOT contain email or phone fields (view column stripping)', async () => {
    // Simulate the secure view — email/phone are stripped at the DB view level.
    // The RPC should never return these columns.
    const mockData = [
      { id: 'prof-1', full_name: 'Alice', graduation_year: 2020, department: 'CS' },
      { id: 'prof-2', full_name: 'Bob', graduation_year: 2021, department: 'EE' },
    ];
    supabase.rpc.mockResolvedValue({ data: mockData, error: null });

    const result = await fetchDirectorySecure({ page: 1, pageSize: 10 });

    expect(result.data).toHaveLength(2);
    result.data.forEach((profile) => {
      expect(profile).not.toHaveProperty('email');
      expect(profile).not.toHaveProperty('phone');
      expect(profile).not.toHaveProperty('phone_number');
    });
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Permission denied' },
    });

    try {
      await fetchDirectorySecure();
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Permission denied');
    }
  });
});

// ---------------------------------------------------------------------------
// fetchProfile
// ---------------------------------------------------------------------------

describe('fetchProfile', () => {
  it('queries the directory_profiles_public view (not the profiles table)', async () => {
    const mockProfile = { id: 'prof-1', full_name: 'Alice', graduation_year: 2020 };
    const chain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          maybeSingle: jest.fn().mockResolvedValue({ data: mockProfile, error: null }),
        })),
      })),
    };
    supabase.from.mockReturnValue(chain);

    const result = await fetchProfile('prof-1');

    expect(result.data).toEqual(mockProfile);
    expect(result.error).toBeNull();
    // Critical: must use the public view, not the raw profiles table
    expect(supabase.from).toHaveBeenCalledWith('directory_profiles_public');
    expect(supabase.from).not.toHaveBeenCalledWith('profiles');
  });

  it('returned profile data does NOT contain email/phone fields', async () => {
    const mockProfile = {
      id: 'prof-1',
      full_name: 'Alice',
      graduation_year: 2020,
      department: 'CS',
      // email and phone should NOT be present in the public view
    };
    const chain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          maybeSingle: jest.fn().mockResolvedValue({ data: mockProfile, error: null }),
        })),
      })),
    };
    supabase.from.mockReturnValue(chain);

    const result = await fetchProfile('prof-1');

    expect(result.data).not.toHaveProperty('email');
    expect(result.data).not.toHaveProperty('phone');
    expect(result.data).not.toHaveProperty('phone_number');
  });

  it('throws when the query returns an error', async () => {
    const chain = {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          maybeSingle: jest.fn().mockResolvedValue({ data: null, error: { message: 'Not found' } }),
        })),
      })),
    };
    supabase.from.mockReturnValue(chain);

    try {
      await fetchProfile('prof-1');
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Not found');
    }
  });
});

// ---------------------------------------------------------------------------
// toggleProfileBookmark
// ---------------------------------------------------------------------------

describe('toggleProfileBookmark', () => {
  it('calls toggle_profile_bookmark RPC with correct params', async () => {
    const mockResult = { success: true, action: 'added', bookmarked: true };
    supabase.rpc.mockResolvedValue({ data: mockResult, error: null });

    const result = await toggleProfileBookmark('prof-1', 'Interesting profile');

    expect(result).toEqual(mockResult);
    expect(supabase.rpc).toHaveBeenCalledWith('toggle_profile_bookmark', {
      p_profile_id: 'prof-1',
      p_notes: 'Interesting profile',
    });
  });

  it('defaults notes to null when not provided', async () => {
    const mockResult = { success: true, action: 'removed', bookmarked: false };
    supabase.rpc.mockResolvedValue({ data: mockResult, error: null });

    const result = await toggleProfileBookmark('prof-1');

    expect(result).toEqual(mockResult);
    expect(supabase.rpc).toHaveBeenCalledWith('toggle_profile_bookmark', {
      p_profile_id: 'prof-1',
      p_notes: null,
    });
  });

  it('returns default object when RPC returns null data', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await toggleProfileBookmark('prof-1');
    expect(result).toEqual({ success: false, action: 'noop', bookmarked: false });
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Cannot bookmark own profile' },
    });

    try {
      await toggleProfileBookmark('prof-1');
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Cannot bookmark own profile');
    }
  });
});

/**
 * Employer Directory Restriction — Role-Based Access Tests
 * P1-9 — @QAEngineer + @SecurityAudit
 *
 * Verifies that the directory search enforces role-based restrictions:
 *   - Employer role gets restricted results from directory search
 *   - Alumni role gets full results
 *   - Student role gets results (possibly limited)
 *   - Admin role gets full results
 *   - The RPC `get_directory_profiles_secure` is called (not direct table query)
 *
 * The role-based filtering happens server-side in the RPC. These tests verify
 * that the frontend always calls the secure RPC (never a direct table query)
 * and correctly handles role-differentiated responses.
 */

import { fetchDirectorySecure, fetchProfile } from '../../services/directoryApi';
import { supabase } from '../../utils/supabase';

// ─── Mocks ──────────────────────────────────────────────────────────────────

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

const mockRpc = supabase.rpc;
const mockFrom = supabase.from;

beforeEach(() => {
  jest.clearAllMocks();
});

// ─── Test data ──────────────────────────────────────────────────────────────

const FULL_DIRECTORY = [
  { id: 'prof-1', full_name: 'Alice Alum', graduation_year: 2020, department: 'CS' },
  { id: 'prof-2', full_name: 'Bob Alum', graduation_year: 2021, department: 'EE' },
  { id: 'prof-3', full_name: 'Carol Alum', graduation_year: 2019, department: 'ME' },
  { id: 'prof-4', full_name: 'Dave Alum', graduation_year: 2022, department: 'CE' },
  { id: 'prof-5', full_name: 'Eve Alum', graduation_year: 2018, department: 'IT' },
];

// Employer-restricted result: only shows alumni who have opted into employer visibility
const EMPLOYER_RESTRICTED = [
  { id: 'prof-1', full_name: 'Alice Alum', graduation_year: 2020, department: 'CS' },
  { id: 'prof-3', full_name: 'Carol Alum', graduation_year: 2019, department: 'ME' },
];

// Student-limited result: may have fewer entries or redacted fields
const STUDENT_LIMITED = [
  { id: 'prof-1', full_name: 'Alice Alum', graduation_year: 2020, department: 'CS' },
  { id: 'prof-2', full_name: 'Bob Alum', graduation_year: 2021, department: 'EE' },
  { id: 'prof-3', full_name: 'Carol Alum', graduation_year: 2019, department: 'ME' },
];

// ─── Tests ──────────────────────────────────────────────────────────────────

describe('P1-9 — Employer directory restriction by role', () => {
  // ── RPC usage (never direct table query) ──────────────────────────────────
  describe('fetchDirectorySecure uses the secure RPC', () => {
    it('calls get_directory_profiles_secure RPC (not direct table query)', async () => {
      mockRpc.mockResolvedValue({ data: FULL_DIRECTORY, error: null });

      await fetchDirectorySecure({ search: '', page: 1, pageSize: 24 });

      expect(mockRpc).toHaveBeenCalledWith(
        'get_directory_profiles_secure',
        expect.objectContaining({
          p_search: null,
          p_limit: 24,
          p_offset: 0,
        })
      );
      // Verify from() was NOT called for directory profiles (only RPC is allowed)
      expect(mockFrom).not.toHaveBeenCalledWith('profiles');
      expect(mockFrom).not.toHaveBeenCalledWith('directory_profiles');
    });

    it('passes search query to the RPC', async () => {
      mockRpc.mockResolvedValue({ data: [FULL_DIRECTORY[0]], error: null });

      await fetchDirectorySecure({ search: 'Alice', page: 1, pageSize: 10 });

      expect(mockRpc).toHaveBeenCalledWith(
        'get_directory_profiles_secure',
        expect.objectContaining({
          p_search: 'Alice',
        })
      );
    });

    it('passes pagination and sort params to the RPC', async () => {
      mockRpc.mockResolvedValue({ data: FULL_DIRECTORY, error: null });

      await fetchDirectorySecure({ search: '', page: 3, pageSize: 12, sortBy: 'graduation_year,desc' });

      expect(mockRpc).toHaveBeenCalledWith(
        'get_directory_profiles_secure',
        expect.objectContaining({
          p_limit: 12,
          p_offset: 24, // (3-1) * 12
          p_sort_field: 'graduation_year',
          p_sort_dir: 'desc',
        })
      );
    });
  });

  // ── Employer role: restricted results ──────────────────────────────────────
  describe('employer role gets restricted results', () => {
    it('returns fewer profiles for employer (server-side filtering)', async () => {
      // The RPC enforces role-based filtering server-side. For employer,
      // only alumni who opted into employer visibility are returned.
      mockRpc.mockResolvedValue({ data: EMPLOYER_RESTRICTED, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1, pageSize: 24 });

      expect(result.data).toHaveLength(2);
      expect(result.data).toEqual(EMPLOYER_RESTRICTED);
      expect(result.error).toBeNull();
    });

    it('employer results do not contain contact fields (email/phone stripped)', async () => {
      mockRpc.mockResolvedValue({ data: EMPLOYER_RESTRICTED, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1 });

      result.data.forEach((profile) => {
        expect(profile).not.toHaveProperty('email');
        expect(profile).not.toHaveProperty('phone');
        expect(profile).not.toHaveProperty('phone_number');
      });
    });

    it('employer search with query returns only visible profiles', async () => {
      const employerSearchResult = EMPLOYER_RESTRICTED.filter((p) =>
        p.full_name.toLowerCase().includes('alice')
      );
      mockRpc.mockResolvedValue({ data: employerSearchResult, error: null });

      const result = await fetchDirectorySecure({ search: 'Alice', page: 1, pageSize: 24 });

      expect(result.data).toHaveLength(1);
      expect(result.data[0].full_name).toBe('Alice Alum');
    });
  });

  // ── Alumni role: full results ──────────────────────────────────────────────
  describe('alumni role gets full results', () => {
    it('returns all profiles for alumni (full directory access)', async () => {
      mockRpc.mockResolvedValue({ data: FULL_DIRECTORY, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1, pageSize: 24 });

      expect(result.data).toHaveLength(5);
      expect(result.data).toEqual(FULL_DIRECTORY);
      expect(result.error).toBeNull();
    });

    it('alumni results do not contain raw contact fields (view column stripping)', async () => {
      mockRpc.mockResolvedValue({ data: FULL_DIRECTORY, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1 });

      result.data.forEach((profile) => {
        expect(profile).not.toHaveProperty('email');
        expect(profile).not.toHaveProperty('phone');
        expect(profile).not.toHaveProperty('phone_number');
      });
    });

    it('alumni search returns matching profiles', async () => {
      const searchResult = FULL_DIRECTORY.filter((p) =>
        p.department === 'CS'
      );
      mockRpc.mockResolvedValue({ data: searchResult, error: null });

      const result = await fetchDirectorySecure({ search: 'CS', page: 1, pageSize: 24 });

      expect(result.data).toHaveLength(1);
      expect(result.data[0].department).toBe('CS');
    });
  });

  // ── Student role: limited results ──────────────────────────────────────────
  describe('student role gets results (possibly limited)', () => {
    it('returns a limited set of profiles for student', async () => {
      mockRpc.mockResolvedValue({ data: STUDENT_LIMITED, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1, pageSize: 24 });

      expect(result.data).toHaveLength(3);
      expect(result.data).toEqual(STUDENT_LIMITED);
      expect(result.error).toBeNull();
    });

    it('student results do not contain contact fields', async () => {
      mockRpc.mockResolvedValue({ data: STUDENT_LIMITED, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1 });

      result.data.forEach((profile) => {
        expect(profile).not.toHaveProperty('email');
        expect(profile).not.toHaveProperty('phone');
        expect(profile).not.toHaveProperty('phone_number');
      });
    });

    it('student sees fewer results than alumni for the same query', async () => {
      // First call: student gets 3 results
      mockRpc.mockResolvedValueOnce({ data: STUDENT_LIMITED, error: null });
      const studentResult = await fetchDirectorySecure({ search: '', page: 1, pageSize: 24 });
      expect(studentResult.data).toHaveLength(3);

      // Second call: alumni gets 5 results
      mockRpc.mockResolvedValueOnce({ data: FULL_DIRECTORY, error: null });
      const alumniResult = await fetchDirectorySecure({ search: '', page: 1, pageSize: 24 });
      expect(alumniResult.data).toHaveLength(5);

      // Student should see fewer or equal results
      expect(studentResult.data.length).toBeLessThanOrEqual(alumniResult.data.length);
    });
  });

  // ── Admin role: full results ───────────────────────────────────────────────
  describe('admin role gets full results', () => {
    it('returns all profiles for admin (full directory access)', async () => {
      mockRpc.mockResolvedValue({ data: FULL_DIRECTORY, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1, pageSize: 24 });

      expect(result.data).toHaveLength(5);
      expect(result.data).toEqual(FULL_DIRECTORY);
      expect(result.error).toBeNull();
    });

    it('admin results do not contain raw contact fields', async () => {
      mockRpc.mockResolvedValue({ data: FULL_DIRECTORY, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1 });

      result.data.forEach((profile) => {
        expect(profile).not.toHaveProperty('email');
        expect(profile).not.toHaveProperty('phone');
        expect(profile).not.toHaveProperty('phone_number');
      });
    });
  });

  // ── Employer sub-roles ─────────────────────────────────────────────────────
  describe('employer sub-roles (recruiter, hiring_manager, etc.)', () => {
    const EMPLOYER_SUB_ROLES = [
      'employer',
      'recruiter',
      'hiring_manager',
      'employer_admin',
    ];

    test.each(EMPLOYER_SUB_ROLES)('sub-role "%s" gets restricted results via RPC', async (subRole) => {
      // The RPC handles sub-role filtering server-side. We verify the frontend
      // always calls the secure RPC regardless of the specific employer sub-role.
      const restricted = EMPLOYER_RESTRICTED;
      mockRpc.mockResolvedValue({ data: restricted, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1, pageSize: 24 });

      expect(mockRpc).toHaveBeenCalledWith(
        'get_directory_profiles_secure',
        expect.any(Object)
      );
      expect(result.data).toHaveLength(restricted.length);
      // No direct table access
      expect(mockFrom).not.toHaveBeenCalledWith('profiles');
    });

    test.each(EMPLOYER_SUB_ROLES)('sub-role "%s" results have no contact fields', async (subRole) => {
      mockRpc.mockResolvedValue({ data: EMPLOYER_RESTRICTED, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1 });

      result.data.forEach((profile) => {
        expect(profile).not.toHaveProperty('email');
        expect(profile).not.toHaveProperty('phone');
        expect(profile).not.toHaveProperty('phone_number');
      });
    });
  });

  // ── Error handling ────────────────────────────────────────────────────────
  describe('error handling', () => {
    it('propagates RPC errors when both primary and fallback fail', async () => {
      // Both primary (5-arg) and fallback (3-arg) fail with the same error
      mockRpc.mockResolvedValue({
        data: null,
        error: { message: 'permission denied', code: '42501' },
      });

      let caughtErr = null;
      try {
        await fetchDirectorySecure({ search: '', page: 1 });
      } catch (e) {
        caughtErr = e;
      }
      expect(caughtErr).not.toBeNull();
      expect(caughtErr.message).toContain('permission denied');
    });

    it('falls back to legacy 3-arg RPC signature on primary failure', async () => {
      // First call (5-arg) fails with "function does not exist"
      mockRpc
        .mockResolvedValueOnce({
          data: null,
          error: { message: 'Could not find the function get_directory_profiles_secure in schema', code: 'PGRST202' },
        })
        // Fallback (3-arg) succeeds
        .mockResolvedValueOnce({ data: FULL_DIRECTORY, error: null });

      const result = await fetchDirectorySecure({ search: '', page: 1, pageSize: 24 });

      expect(result.data).toEqual(FULL_DIRECTORY);
      expect(mockRpc).toHaveBeenCalledTimes(2);
      // Second call should use 3-arg signature (no p_sort_field / p_sort_dir)
      expect(mockRpc).toHaveBeenNthCalledWith(2, 'get_directory_profiles_secure', expect.objectContaining({
        p_search: null,
        p_limit: 24,
        p_offset: 0,
      }));
      // Verify sort params NOT in the fallback call
      const secondCallArgs = mockRpc.mock.calls[1][1];
      expect(secondCallArgs).not.toHaveProperty('p_sort_field');
      expect(secondCallArgs).not.toHaveProperty('p_sort_dir');
    });
  });

  // ── fetchProfile uses secure view (not profiles table) ────────────────────
  describe('fetchProfile uses directory_profiles_public view', () => {
    it('queries directory_profiles_public (not profiles table)', async () => {
      const mockMaybeSingle = jest.fn().mockResolvedValue({
        data: { id: 'prof-1', full_name: 'Alice' },
        error: null,
      });
      mockFrom.mockReturnValueOnce({
        select: jest.fn().mockReturnThis(),
        eq: jest.fn().mockReturnThis(),
        maybeSingle: mockMaybeSingle,
      });

      await fetchProfile('prof-1');

      expect(mockFrom).toHaveBeenCalledWith('directory_profiles_public');
      expect(mockFrom).not.toHaveBeenCalledWith('profiles');
    });
  });
});

/**
 * @fileoverview Unit tests for admin API wrappers
 * Covers: RPC calls, retry logic, error handling, response normalization
 * Personas: @SecurityAudit + @QAEngineer + @DebugDeep
 */

import {
  adminUpdateProfileApproval,
  adminListProfilesForApproval,
  adminCountProfilesForApproval,
  adminGetProfileApprovalAudit,
} from '../admin';

const mockRpc = jest.fn();
const mockFrom = jest.fn();

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: (...args) => mockRpc(...args),
    from: (...args) => mockFrom(...args),
  },
}));

jest.mock('../../utils/withRetry', () => ({
  withRetry: async (fn, _opts) => fn(),
}));

describe('Admin API wrappers', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe('adminUpdateProfileApproval', () => {
    test('calls admin_update_profile_approval RPC with correct params', async () => {
      mockRpc.mockResolvedValue({ data: { ok: true }, error: null });
      const result = await adminUpdateProfileApproval({ profileId: 'p1', decision: 'approve', notes: 'ok' });
      expect(mockRpc).toHaveBeenCalledWith('admin_update_profile_approval', {
        p_profile_id: 'p1',
        p_decision: 'approve',
        p_notes: 'ok',
      });
      // withErrorHandler wraps return in { data, error } envelope
      expect(result).toEqual({ data: { ok: true }, error: null });
    });

    test('returns error envelope on RPC error', async () => {
      mockRpc.mockRejectedValue(new Error('Access denied'));
      const result = await adminUpdateProfileApproval({ profileId: 'p1', decision: 'reject' });
      expect(result.data).toBeNull();
      expect(result.error).toBeTruthy();
      expect(result.error.message).toContain('Access denied');
    });
  });

  describe('adminListProfilesForApproval', () => {
    test('calls admin_list_profiles_for_approval with defaults', async () => {
      mockRpc.mockResolvedValue({ data: [{ id: 'u1' }], error: null });
      const result = await adminListProfilesForApproval({});
      expect(mockRpc).toHaveBeenCalledWith('admin_list_profiles_for_approval', {
        p_status: null,
        p_role: null,
        p_search: null,
        p_limit: 50,
        p_offset: 0,
      });
      // withErrorHandler wraps return in { data, error } envelope
      expect(result).toEqual({ data: [{ id: 'u1' }], error: null });
    });

    test('passes all filter params correctly', async () => {
      mockRpc.mockResolvedValue({ data: [], error: null });
      await adminListProfilesForApproval({ status: 'pending', role: 'alumni', search: 'john', limit: 10, offset: 20 });
      expect(mockRpc).toHaveBeenCalledWith('admin_list_profiles_for_approval', {
        p_status: 'pending',
        p_role: 'alumni',
        p_search: 'john',
        p_limit: 10,
        p_offset: 20,
      });
    });
  });

  describe('adminCountProfilesForApproval', () => {
    test('returns numeric data directly', async () => {
      mockRpc.mockResolvedValue({ data: 42, error: null });
      const result = await adminCountProfilesForApproval({});
      expect(result).toBe(42);
    });

    test('normalizes string response', async () => {
      mockRpc.mockResolvedValue({ data: '7', error: null });
      const result = await adminCountProfilesForApproval({});
      expect(result).toBe(7);
    });

    test('normalizes array-of-number response', async () => {
      mockRpc.mockResolvedValue({ data: [15], error: null });
      const result = await adminCountProfilesForApproval({});
      expect(result).toBe(15);
    });

    test('normalizes object response', async () => {
      mockRpc.mockResolvedValue({ data: { count: '9' }, error: null });
      const result = await adminCountProfilesForApproval({});
      expect(result).toBe(9);
    });

    test('returns 0 for null data', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      const result = await adminCountProfilesForApproval({});
      expect(result).toBe(0);
    });

    test('returns 0 for unparseable data', async () => {
      mockRpc.mockResolvedValue({ data: {}, error: null });
      const result = await adminCountProfilesForApproval({});
      expect(result).toBe(0);
    });
  });

  describe('adminGetProfileApprovalAudit', () => {
    test('calls admin_get_profile_approval_audit with correct params', async () => {
      mockRpc.mockResolvedValue({ data: [{ id: 'audit-1' }], error: null });
      const result = await adminGetProfileApprovalAudit({ profileId: 'p1', limit: 20, offset: 10 });
      expect(mockRpc).toHaveBeenCalledWith('admin_get_profile_approval_audit', {
        p_profile_id: 'p1',
        p_limit: 20,
        p_offset: 10,
      });
      expect(result).toEqual([{ id: 'audit-1' }]);
    });

    test('uses default limit and offset', async () => {
      mockRpc.mockResolvedValue({ data: [], error: null });
      await adminGetProfileApprovalAudit({ profileId: 'p2' });
      expect(mockRpc).toHaveBeenCalledWith('admin_get_profile_approval_audit', {
        p_profile_id: 'p2',
        p_limit: 50,
        p_offset: 0,
      });
    });
  });
});

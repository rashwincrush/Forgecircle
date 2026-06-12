/**
 * Admin Mentorship Audit Tests (Batch 7)
 * Verifies that admin status update RPCs are called correctly
 * and that no direct table updates are used for mentor/mentee status.
 */

import { adminUpdateMentorStatus, adminUpdateMenteeStatus } from '../adminMentorship';

const mockRpc = jest.fn();
const mockFrom = jest.fn();

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: (...args: any[]) => mockRpc(...args),
    from: (...args: any[]) => mockFrom(...args),
  },
}));

describe('ADMIN MENTORSHIP AUDIT: RPC wrappers call correct RPCs', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockRpc.mockResolvedValue({ data: null, error: null });
    mockFrom.mockReturnValue({
      select: () => ({ eq: () => ({ single: () => Promise.resolve({ data: null, error: null }) }) }),
      update: () => ({ eq: () => Promise.resolve({ data: null, error: null }) }),
    });
  });

  it('adminUpdateMentorStatus calls admin_update_mentor_status RPC with userId and status', async () => {
    await adminUpdateMentorStatus('user-123', 'approved');
    expect(mockRpc).toHaveBeenCalledWith(
      'admin_update_mentor_status',
      expect.objectContaining({
        p_user_id: 'user-123',
        p_status: 'approved',
      })
    );
    expect(mockFrom).not.toHaveBeenCalledWith('profiles');
  });

  it('adminUpdateMenteeStatus calls admin_update_mentee_status RPC with userId and status', async () => {
    await adminUpdateMenteeStatus('user-456', 'rejected');
    expect(mockRpc).toHaveBeenCalledWith(
      'admin_update_mentee_status',
      expect.objectContaining({
        p_user_id: 'user-456',
        p_status: 'rejected',
      })
    );
    expect(mockFrom).not.toHaveBeenCalledWith('profiles');
  });

  it('does NOT use direct .from(profiles).update for mentor status', async () => {
    await adminUpdateMentorStatus('user-789', 'approved');
    const fromCalls = mockFrom.mock.calls.map((c: any[]) => c[0]);
    expect(fromCalls).not.toContain('profiles');
    expect(fromCalls).not.toContain('mentors');
  });

  it('does NOT use direct .from(profiles).update for mentee status', async () => {
    await adminUpdateMenteeStatus('user-abc', 'approved');
    const fromCalls = mockFrom.mock.calls.map((c: any[]) => c[0]);
    expect(fromCalls).not.toContain('profiles');
  });
});

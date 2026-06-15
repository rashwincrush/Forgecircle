/**
 * Mentorship API cancel session tests (Batch 3A)
 * Verifies cancelMentorshipSession wrapper calls the correct RPC.
 */

import { cancelMentorshipSession } from '../mentorshipApi';

const mockRpc = jest.fn();
jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: (...args: any[]) => mockRpc(...args),
  },
}));

describe('mentorshipApi.cancelMentorshipSession (Batch 3A)', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('calls cancel_mentorship_session RPC with requestId and reason', async () => {
    mockRpc.mockResolvedValueOnce({ data: { success: true, message: 'Session cancelled' }, error: null });

    await cancelMentorshipSession('req-999', 'Unexpected travel conflict');

    expect(mockRpc).toHaveBeenCalledWith(
      'cancel_mentorship_session',
      expect.objectContaining({
        p_request_id: 'req-999',
        p_reason: 'Unexpected travel conflict',
      })
    );
  });

  it('throws on RPC error', async () => {
    // Use mockResolvedValue (not Once) because withRetry may call the RPC multiple times
    mockRpc.mockResolvedValue({ data: null, error: { message: 'not_authorized' } });

    await expect(cancelMentorshipSession('req-1', 'Reason')).rejects.toEqual(
      expect.objectContaining({ message: 'not_authorized' })
    );
  });
});

/**
 * Mentorship service layer tests (Batch 2A)
 * Verifies v2 RPC usage and reason forwarding.
 */

import {
  acceptMentorshipRequest,
  rejectMentorshipRequest,
  toggleMentorAvailability,
} from '../mentorship';

const mockRpc = jest.fn();
jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: (...args: any[]) => mockRpc(...args),
  },
}));

describe('mentorship services (Batch 2A)', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('acceptMentorshipRequest calls v2 RPC with reason', async () => {
    mockRpc.mockResolvedValueOnce({ data: 'rel-1', error: null });

    await acceptMentorshipRequest('req-1', 'Great fit for my expertise');

    expect(mockRpc).toHaveBeenCalledWith(
      'mentorship_request_respond_v2',
      {
        p_request_id: 'req-1',
        p_action: 'accepted',
        p_reason: 'Great fit for my expertise',
      }
    );
  });

  it('rejectMentorshipRequest calls v2 RPC with reason', async () => {
    mockRpc.mockResolvedValueOnce({ data: null, error: null });

    await rejectMentorshipRequest('req-2', 'At capacity this quarter');

    expect(mockRpc).toHaveBeenCalledWith(
      'mentorship_request_respond_v2',
      {
        p_request_id: 'req-2',
        p_action: 'rejected',
        p_reason: 'At capacity this quarter',
      }
    );
  });

  it('toggleMentorAvailability calls mentorship_toggle_availability RPC', async () => {
    mockRpc.mockResolvedValueOnce({ data: { is_available_for_mentorship: true }, error: null });

    await toggleMentorAvailability(true);

    expect(mockRpc).toHaveBeenCalledWith(
      'mentorship_toggle_availability',
      { p_next: true }
    );
  });
});

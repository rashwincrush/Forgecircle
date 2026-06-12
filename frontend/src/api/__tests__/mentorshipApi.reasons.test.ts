/**
 * Mentorship API reason-forwarding tests (Batch 2A)
 * Verifies that rejection reasons and end reasons are passed through to RPCs.
 */

import {
  respondToMentorshipRequest,
  endMentorshipRelationship,
} from '../mentorshipApi';

const mockRpc = jest.fn();
jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: (...args: any[]) => mockRpc(...args),
  },
}));

describe('mentorshipApi reason forwarding (Batch 2A)', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('forwards rejection reason to mentorship_request_respond_v2', async () => {
    mockRpc.mockResolvedValueOnce({ data: null, error: null });

    await respondToMentorshipRequest('req-456', 'rejected', 'Fully booked');

    expect(mockRpc).toHaveBeenCalledWith(
      'mentorship_request_respond_v2',
      expect.objectContaining({
        p_request_id: 'req-456',
        p_action: 'rejected',
        p_reason: 'Fully booked',
      })
    );
  });

  it('forwards end reason to mentorship_relationship_end', async () => {
    mockRpc.mockResolvedValueOnce({ data: null, error: null });

    await endMentorshipRelationship('rel-999', 'Goals achieved, wrapping up');

    expect(mockRpc).toHaveBeenCalledWith(
      'mentorship_relationship_end',
      expect.objectContaining({
        p_relationship_id: 'rel-999',
        p_reason: 'Goals achieved, wrapping up',
      })
    );
  });

  it('passes null reason when none provided for end relationship', async () => {
    mockRpc.mockResolvedValueOnce({ data: null, error: null });

    await endMentorshipRelationship('rel-111');

    expect(mockRpc).toHaveBeenCalledWith(
      'mentorship_relationship_end',
      expect.objectContaining({
        p_relationship_id: 'rel-111',
        p_reason: null,
      })
    );
  });
});

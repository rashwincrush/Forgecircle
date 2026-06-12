/**
 * Mentorship API unit tests
 * Verifies that all write operations use SECURITY DEFINER RPCs,
 * not direct table writes, and that reason parameters are passed correctly.
 */

import {
  respondToMentorshipRequest,
  endMentorshipRelationship,
  fullDisconnectFromUser,
} from '../mentorshipApi';

// Mock the Supabase client
const mockRpc = jest.fn();
const mockFrom = jest.fn(() => ({
  update: jest.fn(() => ({ eq: jest.fn(() => Promise.resolve({ error: null })) })),
}));

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: (...args: any[]) => mockRpc(...args),
    from: (...args: any[]) => mockFrom(...args),
  },
}));

describe('mentorshipApi', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe('respondToMentorshipRequest', () => {
    it('calls mentorship_request_respond_v2 RPC (not v1)', async () => {
      mockRpc.mockResolvedValueOnce({ data: 'rel-123', error: null });

      await respondToMentorshipRequest('req-123', 'accepted');

      expect(mockRpc).toHaveBeenCalledTimes(1);
      expect(mockRpc).toHaveBeenCalledWith(
        'mentorship_request_respond_v2',
        {
          p_request_id: 'req-123',
          p_action: 'accepted',
          p_reason: null,
        }
      );
    });

    it('passes reject reason to v2 RPC', async () => {
      mockRpc.mockResolvedValueOnce({ data: null, error: null });

      await respondToMentorshipRequest('req-456', 'rejected', 'At capacity for this quarter');

      expect(mockRpc).toHaveBeenCalledWith(
        'mentorship_request_respond_v2',
        {
          p_request_id: 'req-456',
          p_action: 'rejected',
          p_reason: 'At capacity for this quarter',
        }
      );
    });

    it('normalizes relationship_id from string response', async () => {
      mockRpc.mockResolvedValueOnce({ data: 'rel-789', error: null });

      const result = await respondToMentorshipRequest('req-789', 'accepted');

      expect(result.relationshipId).toBe('rel-789');
    });
  });

  describe('endMentorshipRelationship', () => {
    it('calls mentorship_relationship_end RPC with reason', async () => {
      mockRpc.mockResolvedValueOnce({ data: null, error: null });

      await endMentorshipRelationship('rel-999', 'Goals achieved, wrapping up');

      expect(mockRpc).toHaveBeenCalledWith(
        'mentorship_relationship_end',
        {
          p_relationship_id: 'rel-999',
          p_reason: 'Goals achieved, wrapping up',
        }
      );
    });

    it('passes null reason when not provided', async () => {
      mockRpc.mockResolvedValueOnce({ data: null, error: null });

      await endMentorshipRelationship('rel-111');

      expect(mockRpc).toHaveBeenCalledWith(
        'mentorship_relationship_end',
        {
          p_relationship_id: 'rel-111',
          p_reason: null,
        }
      );
    });

    it('never calls supabase.from().update() directly', async () => {
      mockRpc.mockResolvedValueOnce({ data: null, error: null });

      await endMentorshipRelationship('rel-222', 'Scheduling conflict');

      expect(mockFrom).not.toHaveBeenCalled();
    });
  });

  describe('fullDisconnectFromUser', () => {
    it('calls mentorship_full_disconnect RPC with reason', async () => {
      mockRpc.mockResolvedValueOnce({ data: null, error: null });

      await fullDisconnectFromUser('user-abc', 'Inappropriate behavior');

      expect(mockRpc).toHaveBeenCalledWith(
        'mentorship_full_disconnect',
        {
          p_other_user_id: 'user-abc',
          p_reason: 'Inappropriate behavior',
        }
      );
    });

    it('never writes directly to any table', async () => {
      mockRpc.mockResolvedValueOnce({ data: null, error: null });

      await fullDisconnectFromUser('user-xyz');

      expect(mockFrom).not.toHaveBeenCalled();
    });
  });
});

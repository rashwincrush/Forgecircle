// frontend/src/api/__tests__/mentorshipApi.gaps.test.ts
// Enterprise readiness tests for previously uncovered mentorship API paths.

import {
  blockUser,
  openMentorshipChat,
  endAllMentorshipsWithUser,
  fullDisconnectFromUser,
  exportMentorshipData,
  createMentorshipRequest,
} from '../mentorshipApi';
import { supabase } from '../../utils/supabase';
import { withRetry } from '../../utils/withRetry';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
  },
}));

jest.mock('../../utils/withRetry', () => ({
  withRetry: jest.fn((fn) => fn()),
}));

const mockRpc = supabase.rpc as jest.Mock;

beforeEach(() => {
  mockRpc.mockReset();
  (withRetry as jest.Mock).mockImplementation((fn: any) => fn());
});

describe('mentorshipApi — gap closure (enterprise readiness)', () => {
  const VALID_UUID = 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11';

  describe('blockUser', () => {
    it('calls user_block RPC with reason', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await blockUser(VALID_UUID, 'Harassment');
      expect(mockRpc).toHaveBeenCalledWith('user_block', {
        p_other_user_id: VALID_UUID,
        p_reason: 'Harassment',
      });
    });

    it('calls user_block RPC with null reason when empty', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await blockUser(VALID_UUID);
      expect(mockRpc).toHaveBeenCalledWith('user_block', {
        p_other_user_id: VALID_UUID,
        p_reason: null,
      });
    });

    it('throws on missing id', async () => {
      await expect(blockUser('')).rejects.toThrow('is required');
      expect(mockRpc).not.toHaveBeenCalled();
    });

    it('throws on reason exceeding max length', async () => {
      const longReason = 'x'.repeat(501);
      await expect(blockUser(VALID_UUID, longReason)).rejects.toThrow('must be 500 characters or fewer');
      expect(mockRpc).not.toHaveBeenCalled();
    });
  });

  describe('openMentorshipChat', () => {
    it('returns conversationId from string response', async () => {
      mockRpc.mockResolvedValue({ data: 'conv-123', error: null });
      const result = await openMentorshipChat(VALID_UUID);
      expect(result.conversationId).toBe('conv-123');
    });

    it('returns conversationId from object response', async () => {
      mockRpc.mockResolvedValue({ data: { conversation_id: 'conv-456' }, error: null });
      const result = await openMentorshipChat(VALID_UUID);
      expect(result.conversationId).toBe('conv-456');
    });

    it('throws when no conversationId returned', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await expect(openMentorshipChat(VALID_UUID)).rejects.toThrow(
        'DM thread creation failed'
      );
    });

    it('throws on missing id', async () => {
      await expect(openMentorshipChat('')).rejects.toThrow('is required');
    });
  });

  describe('endAllMentorshipsWithUser', () => {
    it('calls mentorship_end_all_between RPC', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await endAllMentorshipsWithUser(VALID_UUID, 'Mutual agreement');
      expect(mockRpc).toHaveBeenCalledWith('mentorship_end_all_between', {
        p_other_user_id: VALID_UUID,
        p_reason: 'Mutual agreement',
      });
    });

    it('throws on missing id', async () => {
      await expect(endAllMentorshipsWithUser('')).rejects.toThrow('is required');
    });
  });

  describe('fullDisconnectFromUser', () => {
    it('calls mentorship_full_disconnect RPC', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await fullDisconnectFromUser(VALID_UUID, 'Inappropriate behavior');
      expect(mockRpc).toHaveBeenCalledWith('mentorship_full_disconnect', {
        p_other_user_id: VALID_UUID,
        p_reason: 'Inappropriate behavior',
      });
    });

    it('throws on missing id', async () => {
      await expect(fullDisconnectFromUser('')).rejects.toThrow('is required');
    });
  });

  describe('exportMentorshipData (GDPR)', () => {
    it('calls mentorship_export_user_data RPC with provided userId', async () => {
      const exportPayload = {
        user_id: VALID_UUID,
        exported_at: new Date().toISOString(),
        requests_sent: [],
        requests_received: [],
        relationships: [],
        sessions: [],
        audit_trail: [],
      };
      mockRpc.mockResolvedValue({ data: exportPayload, error: null });
      const result = await exportMentorshipData(VALID_UUID);
      expect(mockRpc).toHaveBeenCalledWith('mentorship_export_user_data', {
        p_user_id: VALID_UUID,
      });
      expect(result.user_id).toBe(VALID_UUID);
    });

    it('calls mentorship_export_user_data RPC with null when no userId', async () => {
      mockRpc.mockResolvedValue({
        data: { user_id: '', exported_at: '', requests_sent: [] },
        error: null,
      });
      await exportMentorshipData();
      expect(mockRpc).toHaveBeenCalledWith('mentorship_export_user_data', {
        p_user_id: null,
      });
    });

    it('self-exports when userId is empty', async () => {
      mockRpc.mockResolvedValue({
        data: { user_id: '', exported_at: '', requests_sent: [] },
        error: null,
      });
      await exportMentorshipData('');
      expect(mockRpc).toHaveBeenCalledWith('mentorship_export_user_data', {
        p_user_id: null,
      });
    });
  });

  describe('createMentorshipRequest — validation', () => {
    it('throws on missing mentorId', async () => {
      await expect(createMentorshipRequest('', 'Hello')).rejects.toThrow('is required');
    });

    it('throws on message exceeding max length', async () => {
      const longMessage = 'x'.repeat(2001);
      await expect(createMentorshipRequest(VALID_UUID, longMessage)).rejects.toThrow(
        'must be 2000 characters or fewer'
      );
    });

    it('trims empty message/goals to null', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await createMentorshipRequest(VALID_UUID, '   ', '   ');
      expect(mockRpc).toHaveBeenCalledWith('mentorship_request_create', {
        p_mentor_id: VALID_UUID,
        p_message: null,
        p_goals: null,
      });
    });
  });
});

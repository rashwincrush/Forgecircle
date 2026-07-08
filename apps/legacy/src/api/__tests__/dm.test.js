/**
 * DM API — Unit Tests
 * FADOS V4 — @QAEngineer + @SecurityAudit
 * Date: 2026-06-16
 */

import {
  ensureDmThreadWith,
  sendDmMessage,
  fetchMyThreads,
  findMyThreadById,
  findMyThreadByOtherUserId,
  mapDmErrorToMessage,
  reportDmMessage,
  exportDmData,
  fetchThreadMessages,
} from '../dm';
import { supabase } from '../../utils/supabase';
import { withRetry } from '../../utils/withRetry';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: { getUser: jest.fn() },
    rpc: jest.fn(),
    from: jest.fn(() => ({
      select: jest.fn().mockReturnThis(),
      order: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      is: jest.fn().mockReturnThis(),
      gte: jest.fn().mockReturnThis(),
      lt: jest.fn().mockReturnThis(),
      limit: jest.fn().mockReturnThis(),
    })),
  },
}));

jest.mock('../../utils/withRetry', () => ({
  withRetry: jest.fn((fn) => fn()),
}));

const mockRpc = supabase.rpc;
const mockFrom = supabase.from;
const mockGetUser = supabase.auth.getUser;

beforeEach(() => {
  jest.clearAllMocks();
  withRetry.mockImplementation((fn) => fn());
});

describe('dm.js — enterprise readiness', () => {
  const VALID_UUID = 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11';
  const VALID_UUID2 = 'b1ffcdaa-ad1c-5f19-cc7e-7ccace491b22';

  describe('ensureDmThreadWith', () => {
    it('throws when otherUserId is missing', async () => {
      await expect(ensureDmThreadWith('')).rejects.toThrow('otherUserId required');
    });

    it('throws when not authenticated', async () => {
      mockGetUser.mockResolvedValue({ data: { user: null }, error: null });
      await expect(ensureDmThreadWith(VALID_UUID2)).rejects.toThrow('Not authenticated');
    });

    it('throws on invalid UUID format', async () => {
      mockGetUser.mockResolvedValue({ data: { user: { id: VALID_UUID } }, error: null });
      await expect(ensureDmThreadWith('not-a-uuid')).rejects.toThrow('invalid-peer');
    });

    it('throws when trying to message self', async () => {
      mockGetUser.mockResolvedValue({ data: { user: { id: VALID_UUID } }, error: null });
      await expect(ensureDmThreadWith(VALID_UUID)).rejects.toThrow('invalid-peer');
    });

    it('returns thread id on success', async () => {
      mockGetUser.mockResolvedValue({ data: { user: { id: VALID_UUID } }, error: null });
      mockRpc.mockResolvedValue({ data: VALID_UUID2, error: null });
      const result = await ensureDmThreadWith(VALID_UUID2);
      expect(result).toBe(VALID_UUID2);
      expect(mockRpc).toHaveBeenCalledWith('ensure_dm_thread_with', { p_other: VALID_UUID2 });
    });
  });

  describe('sendDmMessage', () => {
    it('throws when threadId is missing', async () => {
      await expect(sendDmMessage('', 'hello')).rejects.toThrow('threadId required');
    });

    it('throws when body is empty', async () => {
      await expect(sendDmMessage(VALID_UUID, '')).rejects.toThrow('Message body cannot be empty');
      await expect(sendDmMessage(VALID_UUID, '   ')).rejects.toThrow('Message body cannot be empty');
    });

    it('throws when body exceeds max length', async () => {
      const longBody = 'x'.repeat(4001);
      await expect(sendDmMessage(VALID_UUID, longBody)).rejects.toThrow('4000 characters or fewer');
    });

    it('trims body before sending', async () => {
      mockRpc.mockResolvedValue({ data: 'msg-123', error: null });
      await sendDmMessage(VALID_UUID, '  hello  ');
      expect(mockRpc).toHaveBeenCalledWith('send_dm_message', expect.objectContaining({
        p_thread_id: VALID_UUID,
        p_body: 'hello',
      }));
    });

    it('returns message id on success', async () => {
      mockRpc.mockResolvedValue({ data: 'msg-123', error: null });
      const result = await sendDmMessage(VALID_UUID, 'hello');
      expect(result).toBe('msg-123');
    });

    it('sends metadata when provided', async () => {
      mockRpc.mockResolvedValue({ data: 'msg-456', error: null });
      await sendDmMessage(VALID_UUID, 'hi', { message_type: 'file', attachment_url: 'http://example.com/f.pdf' });
      const callArg = mockRpc.mock.calls[0][1];
      expect(callArg.p_meta).toMatchObject({
        message_type: 'file',
        attachment_url: 'http://example.com/f.pdf',
      });
    });
  });

  describe('fetchMyThreads', () => {
    it('returns threads on success', async () => {
      const threads = [{ thread_id: 't1', other_user_id: VALID_UUID2 }];
      const orderMock = jest.fn().mockResolvedValue({ data: threads, error: null });
      const selectMock = jest.fn().mockReturnValue({ order: orderMock });
      mockFrom.mockReturnValue({ select: selectMock });

      const result = await fetchMyThreads();
      expect(result).toEqual(threads);
      expect(mockFrom).toHaveBeenCalledWith('v_my_dm_threads');
    });

    it('returns empty array on error', async () => {
      const orderMock = jest.fn().mockResolvedValue({ data: null, error: new Error('db error') });
      const selectMock = jest.fn().mockReturnValue({ order: orderMock });
      mockFrom.mockReturnValue({ select: selectMock });

      await expect(fetchMyThreads()).rejects.toThrow('db error');
    });
  });

  describe('findMyThreadById', () => {
    it('returns null when threadId is empty', async () => {
      const result = await findMyThreadById('');
      expect(result).toBeNull();
    });

    it('finds thread by id', async () => {
      const threads = [{ thread_id: 't1', other_user_id: VALID_UUID2 }];
      const orderMock = jest.fn().mockResolvedValue({ data: threads, error: null });
      const selectMock = jest.fn().mockReturnValue({ order: orderMock });
      mockFrom.mockReturnValue({ select: selectMock });

      const result = await findMyThreadById('t1');
      expect(result).toEqual(threads[0]);
    });
  });

  describe('findMyThreadByOtherUserId', () => {
    it('returns null when otherUserId is empty', async () => {
      const result = await findMyThreadByOtherUserId('');
      expect(result).toBeNull();
    });

    it('finds thread by other user id', async () => {
      const threads = [{ thread_id: 't1', other_user_id: VALID_UUID2 }];
      const orderMock = jest.fn().mockResolvedValue({ data: threads, error: null });
      const selectMock = jest.fn().mockReturnValue({ order: orderMock });
      mockFrom.mockReturnValue({ select: selectMock });

      const result = await findMyThreadByOtherUserId(VALID_UUID2);
      expect(result).toEqual(threads[0]);
    });
  });

  describe('reportDmMessage', () => {
    it('throws when messageId is missing', async () => {
      await expect(reportDmMessage('', 'spam')).rejects.toThrow('messageId required');
    });

    it('throws when reason is empty', async () => {
      await expect(reportDmMessage(VALID_UUID, '')).rejects.toThrow('reason required');
      await expect(reportDmMessage(VALID_UUID, '   ')).rejects.toThrow('reason required');
    });

    it('throws when reason exceeds max length', async () => {
      const longReason = 'x'.repeat(501);
      await expect(reportDmMessage(VALID_UUID, longReason)).rejects.toThrow('500 characters or fewer');
    });

    it('throws when details exceed max length', async () => {
      const longDetails = 'x'.repeat(2001);
      await expect(reportDmMessage(VALID_UUID, 'spam', longDetails)).rejects.toThrow('2000 characters or fewer');
    });

    it('calls report_dm_message RPC correctly', async () => {
      mockRpc.mockResolvedValue({ data: 'report-1', error: null });
      const result = await reportDmMessage(VALID_UUID, 'Harassment', 'Details here');
      expect(result).toBe('report-1');
      expect(mockRpc).toHaveBeenCalledWith('report_dm_message', {
        p_message_id: VALID_UUID,
        p_reason: 'Harassment',
        p_details: 'Details here',
      });
    });

    it('passes null details when empty', async () => {
      mockRpc.mockResolvedValue({ data: 'report-2', error: null });
      await reportDmMessage(VALID_UUID, 'Spam', '');
      expect(mockRpc).toHaveBeenCalledWith('report_dm_message', {
        p_message_id: VALID_UUID,
        p_reason: 'Spam',
        p_details: null,
      });
    });
  });

  describe('exportDmData', () => {
    it('calls dm_export_user_data RPC with provided userId', async () => {
      const exportPayload = {
        user_id: VALID_UUID,
        exported_at: new Date().toISOString(),
        threads: [],
        messages: [],
        reports_sent: [],
        reports_received: [],
      };
      mockRpc.mockResolvedValue({ data: exportPayload, error: null });
      const result = await exportDmData(VALID_UUID);
      expect(mockRpc).toHaveBeenCalledWith('dm_export_user_data', { p_user_id: VALID_UUID });
      expect(result.user_id).toBe(VALID_UUID);
    });

    it('calls dm_export_user_data RPC with null when no userId', async () => {
      mockRpc.mockResolvedValue({
        data: { user_id: '', exported_at: '', threads: [], messages: [], reports_sent: [], reports_received: [] },
        error: null,
      });
      await exportDmData();
      expect(mockRpc).toHaveBeenCalledWith('dm_export_user_data', { p_user_id: null });
    });
  });

  describe('fetchThreadMessages', () => {
    it('throws when threadId is missing', async () => {
      await expect(fetchThreadMessages('')).rejects.toThrow('threadId required');
    });

    it('returns normalized messages', async () => {
      const msgs = [
        { id: 'm1', body: 'hello', metadata: { message_type: 'text' } },
        { id: 'm2', body: 'file', metadata: { message_type: 'file', attachment_url: 'http://a.com/f.pdf' } },
      ];
      const limitMock = jest.fn().mockResolvedValue({ data: msgs, error: null });
      const orderMock = jest.fn().mockReturnValue({ limit: limitMock });
      const isMock = jest.fn().mockReturnValue({ order: orderMock });
      const eqMock = jest.fn().mockReturnValue({ is: isMock });
      const selectMock = jest.fn().mockReturnValue({ eq: eqMock });
      mockFrom.mockReturnValue({ select: selectMock });

      const result = await fetchThreadMessages(VALID_UUID);
      expect(result[0].content).toBe('hello');
      expect(result[0].message_type).toBe('text');
      expect(result[1].attachment_url).toBe('http://a.com/f.pdf');
    });

    it('applies since filter', async () => {
      const since = new Date().toISOString();
      const limitMock = jest.fn().mockResolvedValue({ data: [], error: null });
      const orderMock = jest.fn().mockReturnValue({ limit: limitMock });
      const gteMock = jest.fn().mockReturnValue({ order: orderMock });
      const isMock = jest.fn().mockReturnValue({ gte: gteMock });
      const eqMock = jest.fn().mockReturnValue({ is: isMock });
      const selectMock = jest.fn().mockReturnValue({ eq: eqMock });
      mockFrom.mockReturnValue({ select: selectMock });

      await fetchThreadMessages(VALID_UUID, { since });
      expect(gteMock).toHaveBeenCalledWith('created_at', since);
    });

    it('applies before cursor and limit', async () => {
      const before = new Date().toISOString();
      const limitMock = jest.fn().mockResolvedValue({ data: [], error: null });
      const orderMock = jest.fn().mockReturnValue({ limit: limitMock });
      const ltMock = jest.fn().mockReturnValue({ order: orderMock });
      const isMock = jest.fn().mockReturnValue({ lt: ltMock });
      const eqMock = jest.fn().mockReturnValue({ is: isMock });
      const selectMock = jest.fn().mockReturnValue({ eq: eqMock });
      mockFrom.mockReturnValue({ select: selectMock });

      await fetchThreadMessages(VALID_UUID, { before, limit: 50 });
      expect(ltMock).toHaveBeenCalledWith('created_at', before);
      expect(limitMock).toHaveBeenCalledWith(50);
    });
  });

  describe('mapDmErrorToMessage', () => {
    it('maps not a participant', () => {
      expect(mapDmErrorToMessage({ message: 'not a participant' })).toContain('cannot send');
    });

    it('maps connection required', () => {
      expect(mapDmErrorToMessage({ message: 'are_connected' })).toContain('must be connected');
      expect(mapDmErrorToMessage({ message: 'connection required' })).toContain('must be connected');
    });

    it('maps approval required', () => {
      expect(mapDmErrorToMessage({ message: 'fully approved' })).toContain('must be approved');
    });

    it('maps rate limit', () => {
      expect(mapDmErrorToMessage({ message: 'rate_limit_exceeded' })).toContain('slow down');
      expect(mapDmErrorToMessage({ message: 'too many' })).toContain('slow down');
    });

    it('returns fallback for unknown errors', () => {
      expect(mapDmErrorToMessage({ message: 'random error' })).toContain('Something went wrong');
      expect(mapDmErrorToMessage(null)).toContain('Something went wrong');
    });
  });
});

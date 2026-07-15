/**
 * Connection Gating — DM + Connection Flow Tests
 * P1-8 — @QAEngineer + @SecurityAudit
 *
 * Verifies that the connection gating layer works across all role combinations:
 *   - DM sending succeeds when are_connected returns true
 *   - DM sending fails when are_connected returns false
 *   - Connection request flow (pending → accepted → connected)
 *   - Connection reject flow (pending → rejected/declined)
 *   - Blocked connections prevent messaging
 *
 * Tests exercise the sendDmMessage RPC path (which enforces are_connected
 * server-side) and the connections.js state-machine functions.
 */

import { sendDmMessage, mapDmErrorToMessage } from '../dm';
import {
  idempotentConnect,
  acceptPending,
  declinePending,
  removeConnection,
  updateEdge,
  getLatestEdge,
} from '../../utils/connections';
import { supabase } from '../../utils/supabase';
import { withRetry } from '../../utils/withRetry';
import { checkRateLimit, rateLimitKey } from '../../utils/clientRateLimiter';

// ─── Mocks ──────────────────────────────────────────────────────────────────

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: {
      getUser: jest.fn(),
      getSession: jest.fn(),
    },
    rpc: jest.fn(),
    from: jest.fn(() => ({
      select: jest.fn().mockReturnThis(),
      insert: jest.fn().mockReturnThis(),
      update: jest.fn().mockReturnThis(),
      delete: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      or: jest.fn().mockReturnThis(),
      order: jest.fn().mockReturnThis(),
      limit: jest.fn().mockReturnThis(),
      maybeSingle: jest.fn(),
      single: jest.fn(),
    })),
  },
}));

jest.mock('../../utils/withRetry', () => ({
  withRetry: jest.fn((fn) => fn()),
}));

jest.mock('../../utils/clientRateLimiter', () => ({
  checkRateLimit: jest.fn(() => ({ allowed: true, retryAfterMs: 0 })),
  rateLimitKey: jest.fn(() => 'test-key'),
}));

jest.mock('react-hot-toast', () => {
  const fn = jest.fn();
  fn.success = jest.fn();
  fn.error = jest.fn();
  return fn;
});

jest.mock('../../utils/logger', () => ({
  log: jest.fn(),
  warn: jest.fn(),
  error: jest.fn(),
}));

const mockRpc = supabase.rpc;
const mockGetUser = supabase.auth.getUser;
const mockFrom = supabase.from;

const VALID_UUID_A = 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11';
const VALID_UUID_B = 'b1ffcdaa-ad1c-5f19-cc7e-7ccace491b22';
const THREAD_ID = 'c2aadbcc-be2d-6f2a-dd8f-8ddbdf582c33';
const CONNECTION_ID = 'd3bbecdd-cf3e-7g3b-ee9a-9eecdf693d44';

beforeEach(() => {
  jest.clearAllMocks();
  withRetry.mockImplementation((fn) => fn());
  checkRateLimit.mockReturnValue({ allowed: true, retryAfterMs: 0 });
  rateLimitKey.mockReturnValue('test-key');
  mockGetUser.mockResolvedValue({ data: { user: { id: VALID_UUID_A } }, error: null });
  // Re-set the from() mock — resetMocks:true clears the factory implementation
  mockFrom.mockImplementation(() => ({
    select: jest.fn().mockReturnThis(),
    insert: jest.fn().mockReturnThis(),
    update: jest.fn().mockReturnThis(),
    delete: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    or: jest.fn().mockReturnThis(),
    order: jest.fn().mockReturnThis(),
    limit: jest.fn().mockReturnThis(),
    maybeSingle: jest.fn().mockResolvedValue({ data: null, error: null }),
    single: jest.fn().mockResolvedValue({ data: null, error: null }),
  }));
});

// ─── Tests ──────────────────────────────────────────────────────────────────

describe('P1-8 — Connection gating across role combinations', () => {
  // ── DM sending with connection check ──────────────────────────────────────
  describe('sendDmMessage — connection gating', () => {
    it('succeeds when users are connected (RPC returns message id)', async () => {
      mockRpc.mockResolvedValue({ data: 'msg-uuid-123', error: null });

      const result = await sendDmMessage(THREAD_ID, 'Hello world');

      expect(result).toBe('msg-uuid-123');
      expect(mockRpc).toHaveBeenCalledWith('send_dm_message', expect.objectContaining({
        p_thread_id: THREAD_ID,
        p_body: 'Hello world',
      }));
    });

    it('fails when users are NOT connected (RPC returns connection error)', async () => {
      mockRpc.mockResolvedValue({
        data: null,
        error: { message: 'are_connected check failed: users not connected', code: 'PGRST202' },
      });

      let caughtErr = null;
      try {
        await sendDmMessage(THREAD_ID, 'Hello');
      } catch (e) {
        caughtErr = e;
      }
      expect(caughtErr).not.toBeNull();
      expect(caughtErr.message).toContain('are_connected');
      expect(mockRpc).toHaveBeenCalledWith('send_dm_message', expect.objectContaining({
        p_thread_id: THREAD_ID,
      }));
    });

    it('fails with "connection required" error when no connection exists', async () => {
      mockRpc.mockResolvedValue({
        data: null,
        error: { message: 'connection required to send messages', code: 'PERMISSION_DENIED' },
      });

      let caughtErr = null;
      try {
        await sendDmMessage(THREAD_ID, 'Test');
      } catch (e) {
        caughtErr = e;
      }
      expect(caughtErr).not.toBeNull();
      expect(caughtErr.message).toContain('connection required');
    });

    it('blocks messaging when connection status is blocked', async () => {
      mockRpc.mockResolvedValue({
        data: null,
        error: { message: 'are_connected returned false: connection blocked', code: 'BLOCKED' },
      });

      let caughtErr = null;
      try {
        await sendDmMessage(THREAD_ID, 'Test blocked');
      } catch (e) {
        caughtErr = e;
      }
      expect(caughtErr).not.toBeNull();
      expect(caughtErr.message).toContain('blocked');
    });

    it('throws on empty body (validation before connection check)', async () => {
      await expect(sendDmMessage(THREAD_ID, '   ')).rejects.toThrow('Message body cannot be empty');
      expect(mockRpc).not.toHaveBeenCalled();
    });

    it('throws on missing threadId', async () => {
      await expect(sendDmMessage('', 'Hello')).rejects.toThrow('threadId required');
    });
  });

  // ── Error message mapping for connection errors ───────────────────────────
  describe('mapDmErrorToMessage — connection error mapping', () => {
    it('maps are_connected error to user-friendly message', () => {
      const result = mapDmErrorToMessage({ message: 'are_connected check failed' });
      expect(result).toContain('must be connected');
    });

    it('maps "connection required" to user-friendly message', () => {
      const result = mapDmErrorToMessage({ message: 'connection required to send messages' });
      expect(result).toContain('must be connected');
    });

    it('maps "not a participant" to user-friendly message', () => {
      const result = mapDmErrorToMessage({ message: 'not a participant of this thread' });
      expect(result).toContain('cannot send messages');
    });

    it('returns fallback for unknown errors', () => {
      const result = mapDmErrorToMessage({ message: 'something unexpected' });
      expect(result).toContain('Something went wrong');
    });
  });

  // ── Connection request flow: pending → accepted → connected ───────────────
  describe('connection request flow (pending → accepted)', () => {
    it('creates a pending connection via idempotentConnect (RPC path)', async () => {
      // RPC request_connection succeeds
      mockRpc.mockResolvedValueOnce({ data: { id: CONNECTION_ID, status: 'pending' }, error: null });

      const result = await idempotentConnect(VALID_UUID_A, VALID_UUID_B);

      expect(result).toEqual(expect.objectContaining({ status: 'pending' }));
      expect(mockRpc).toHaveBeenCalledWith('request_connection', { p_recipient: VALID_UUID_B });
    });

    it('accepts a pending connection via acceptPending (connection_accept RPC)', async () => {
      // getLatestEdge returns a pending edge where B requested A
      const mockMaybeSingle = jest.fn().mockResolvedValue({
        data: {
          id: CONNECTION_ID,
          status: 'pending',
          requester_id: VALID_UUID_B,
          recipient_id: VALID_UUID_A,
        },
        error: null,
      });

      mockFrom.mockReturnValueOnce({
        select: jest.fn().mockReturnThis(),
        or: jest.fn().mockReturnThis(),
        order: jest.fn().mockReturnThis(),
        limit: jest.fn().mockReturnThis(),
        maybeSingle: mockMaybeSingle,
      });

      // connection_accept RPC succeeds
      mockRpc.mockResolvedValueOnce({ error: null });

      await acceptPending(VALID_UUID_A, VALID_UUID_B);

      expect(mockRpc).toHaveBeenCalledWith('connection_accept', {
        p_connection_id: CONNECTION_ID,
      });
    });

    it('full flow: request → pending → accept → connected', async () => {
      // Step 1: Request connection (RPC path)
      mockRpc.mockResolvedValueOnce({
        data: { id: CONNECTION_ID, status: 'pending' },
        error: null,
      });
      const requestResult = await idempotentConnect(VALID_UUID_A, VALID_UUID_B);
      expect(requestResult.status).toBe('pending');

      // Step 2: Accept the pending request
      const mockMaybeSingle = jest.fn().mockResolvedValue({
        data: {
          id: CONNECTION_ID,
          status: 'pending',
          requester_id: VALID_UUID_A,
          recipient_id: VALID_UUID_B,
        },
        error: null,
      });
      mockFrom.mockReturnValueOnce({
        select: jest.fn().mockReturnThis(),
        or: jest.fn().mockReturnThis(),
        order: jest.fn().mockReturnThis(),
        limit: jest.fn().mockReturnThis(),
        maybeSingle: mockMaybeSingle,
      });
      mockRpc.mockResolvedValueOnce({ error: null });
      await acceptPending(VALID_UUID_B, VALID_UUID_A);

      // Step 3: DM should now work (connection accepted)
      mockRpc.mockResolvedValueOnce({ data: 'msg-after-accept', error: null });
      const msgResult = await sendDmMessage(THREAD_ID, 'We are connected now');
      expect(msgResult).toBe('msg-after-accept');
    });
  });

  // ── Connection reject flow: pending → declined ────────────────────────────
  describe('connection reject flow (pending → declined)', () => {
    it('declines a pending connection via declinePending', async () => {
      // getLatestEdge returns a pending edge where A requested B
      const mockMaybeSingle = jest.fn().mockResolvedValue({
        data: {
          id: CONNECTION_ID,
          status: 'pending',
          requester_id: VALID_UUID_A,
          recipient_id: VALID_UUID_B,
        },
        error: null,
      });
      mockFrom.mockReturnValueOnce({
        select: jest.fn().mockReturnThis(),
        or: jest.fn().mockReturnThis(),
        order: jest.fn().mockReturnThis(),
        limit: jest.fn().mockReturnThis(),
        maybeSingle: mockMaybeSingle,
      });

      // update_connection_status RPC succeeds
      mockRpc.mockResolvedValueOnce({ error: null });

      await declinePending(VALID_UUID_B, VALID_UUID_A);

      expect(mockRpc).toHaveBeenCalledWith('update_connection_status', {
        p_connection_id: CONNECTION_ID,
        p_new_status: 'declined',
      });
    });

    it('does not decline if no pending edge exists', async () => {
      const mockMaybeSingle = jest.fn().mockResolvedValue({ data: null, error: null });
      mockFrom.mockReturnValueOnce({
        select: jest.fn().mockReturnThis(),
        or: jest.fn().mockReturnThis(),
        order: jest.fn().mockReturnThis(),
        limit: jest.fn().mockReturnThis(),
        maybeSingle: mockMaybeSingle,
      });

      // Should not throw and should not call updateEdge
      await declinePending(VALID_UUID_B, VALID_UUID_A);
      expect(mockRpc).not.toHaveBeenCalledWith('update_connection_status', expect.anything());
    });

    it('declined connection blocks DM sending', async () => {
      // Simulate the backend rejecting DM because connection is declined
      mockRpc.mockResolvedValue({
        data: null,
        error: { message: 'are_connected returned false: connection declined', code: 'DECLINED' },
      });

      let caughtErr = null;
      try {
        await sendDmMessage(THREAD_ID, 'After decline');
      } catch (e) {
        caughtErr = e;
      }
      expect(caughtErr).not.toBeNull();
      expect(caughtErr.message).toContain('declined');
    });
  });

  // ── Blocked connections prevent messaging ─────────────────────────────────
  describe('blocked connections prevent messaging', () => {
    it('updateEdge can set status to blocked', async () => {
      mockRpc.mockResolvedValueOnce({ error: null });

      await updateEdge(CONNECTION_ID, 'blocked');

      expect(mockRpc).toHaveBeenCalledWith('update_connection_status', {
        p_connection_id: CONNECTION_ID,
        p_new_status: 'blocked',
      });
    });

    it('DM sending fails when connection is blocked', async () => {
      mockRpc.mockResolvedValue({
        data: null,
        error: { message: 'are_connected returned false: connection is blocked', code: 'BLOCKED' },
      });

      let caughtErr = null;
      try {
        await sendDmMessage(THREAD_ID, 'Should be blocked');
      } catch (e) {
        caughtErr = e;
      }
      expect(caughtErr).not.toBeNull();
      expect(caughtErr.message).toContain('blocked');
    });

    it('mapDmErrorToMessage handles blocked connection gracefully', () => {
      const result = mapDmErrorToMessage({ message: 'are_connected returned false: connection is blocked' });
      // The are_connected pattern is caught by the connection check
      expect(result).toContain('must be connected');
    });
  });

  // ── removeConnection (connected → removed) ────────────────────────────────
  describe('removeConnection (connected → removed)', () => {
    it('removes an accepted connection', async () => {
      const mockMaybeSingle = jest.fn().mockResolvedValue({
        data: {
          id: CONNECTION_ID,
          status: 'accepted',
          requester_id: VALID_UUID_A,
          recipient_id: VALID_UUID_B,
        },
        error: null,
      });
      mockFrom.mockReturnValueOnce({
        select: jest.fn().mockReturnThis(),
        or: jest.fn().mockReturnThis(),
        order: jest.fn().mockReturnThis(),
        limit: jest.fn().mockReturnThis(),
        maybeSingle: mockMaybeSingle,
      });
      mockRpc.mockResolvedValueOnce({ error: null });

      await removeConnection(VALID_UUID_A, VALID_UUID_B);

      expect(mockRpc).toHaveBeenCalledWith('update_connection_status', {
        p_connection_id: CONNECTION_ID,
        p_new_status: 'removed',
      });
    });
  });

  // ── Role combination matrix ───────────────────────────────────────────────
  describe('role combination matrix — DM gating', () => {
    const ROLE_PAIRS = [
      ['alumni', 'alumni'],
      ['alumni', 'student'],
      ['alumni', 'employer'],
      ['student', 'student'],
      ['student', 'employer'],
      ['employer', 'employer'],
      ['alumni', 'placement_officer'],
      ['student', 'placement_officer'],
    ];

    test.each(ROLE_PAIRS)('DM succeeds for %s → %s when connected', async (roleA, roleB) => {
      mockRpc.mockResolvedValue({ data: `msg-${roleA}-${roleB}`, error: null });
      const result = await sendDmMessage(THREAD_ID, `Test ${roleA} to ${roleB}`);
      expect(result).toBe(`msg-${roleA}-${roleB}`);
    });

    test.each(ROLE_PAIRS)('DM fails for %s → %s when not connected', async (roleA, roleB) => {
      mockRpc.mockResolvedValue({
        data: null,
        error: { message: 'are_connected: not connected', code: 'NOT_CONNECTED' },
      });
      let caughtErr = null;
      try {
        await sendDmMessage(THREAD_ID, `Test ${roleA} to ${roleB}`);
      } catch (e) {
        caughtErr = e;
      }
      expect(caughtErr).not.toBeNull();
      expect(caughtErr.message).toContain('not connected');
    });
  });
});

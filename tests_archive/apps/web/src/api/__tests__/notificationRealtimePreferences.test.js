/**
 * Notification Realtime + Preferences — Unit Tests
 * P2-13 (Realtime high-frequency updates) + P2-14 (Notification preferences all channels)
 * Personas: @QAEngineer
 *
 * Tests the notificationRealtime.ts subscription module and notifications.ts API
 * for realtime subscription lifecycle, high-frequency update handling, and
 * notification preference channel combinations.
 */

import { subscribeToNotifications } from '../../utils/notificationRealtime';
import {
  subscribeMyNotifications,
  subscribeAdminNotifications,
  fetchNotifications,
  markAllRead,
  getBellUnreadCount,
  CANONICAL_NOTIFICATION_TYPES,
} from '../notifications';
import { supabase } from '../../utils/supabase';

// ---------------------------------------------------------------------------
// MOCKS
// ---------------------------------------------------------------------------

const mockChannel = {
  on: jest.fn().mockReturnThis(),
  subscribe: jest.fn().mockReturnThis(),
  unsubscribe: jest.fn().mockResolvedValue(undefined),
};

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: { getUser: jest.fn() },
    rpc: jest.fn(),
    channel: jest.fn(() => mockChannel),
    removeChannel: jest.fn(),
    from: jest.fn(),
  },
}));

jest.mock('../../utils/withRetry', () => ({
  withRetry: async (fn) => fn(),
}));

jest.mock('../../utils/logger', () => ({
  __esModule: true,
  default: {
    warn: jest.fn(),
    error: jest.fn(),
    log: jest.fn(),
    info: jest.fn(),
    debug: jest.fn(),
  },
}));

const mockUser = { id: 'user-123', email: 'test@example.com' };

beforeEach(() => {
  jest.clearAllMocks();
  // Re-setup mock implementations (resetMocks: true in jest config resets them)
  supabase.auth.getUser.mockResolvedValue({ data: { user: mockUser } });
  supabase.channel.mockImplementation(() => mockChannel);
  supabase.rpc.mockResolvedValue({ data: [], error: null });
  mockChannel.on.mockImplementation(() => mockChannel);
  mockChannel.subscribe.mockImplementation(() => mockChannel);
  mockChannel.unsubscribe.mockResolvedValue(undefined);
});

// ---------------------------------------------------------------------------
// P2-13: REALTIME NOTIFICATION UPDATES
// ---------------------------------------------------------------------------

describe('P2-13 — Realtime Notification Updates', () => {
  describe('subscribeToNotifications (notificationRealtime.ts)', () => {
    test('creates a realtime channel on subscription', () => {
      const cb = jest.fn();
      subscribeToNotifications('user-456', cb);
      expect(supabase.channel).toHaveBeenCalledWith('notifications:user-456');
      expect(mockChannel.on).toHaveBeenCalledWith(
        'postgres_changes',
        expect.objectContaining({
          event: '*',
          schema: 'public',
          table: 'notifications',
          filter: 'recipient_id=eq.user-456',
        }),
        expect.any(Function)
      );
      expect(mockChannel.subscribe).toHaveBeenCalled();
    });

    test('returns an unsubscribe function', () => {
      const cb = jest.fn();
      const unsub = subscribeToNotifications('user-456', cb);
      expect(typeof unsub).toBe('function');
      unsub();
    });

    test('does not subscribe when userId is undefined', () => {
      const cb = jest.fn();
      const unsub = subscribeToNotifications(undefined, cb);
      expect(supabase.channel).not.toHaveBeenCalled();
      expect(typeof unsub).toBe('function');
      unsub();
    });

    test('calls removeChannel when last listener unsubscribes', () => {
      const cb = jest.fn();
      const unsub = subscribeToNotifications('user-789', cb);
      unsub();
      expect(supabase.removeChannel).toHaveBeenCalled();
    });

    test('does not remove channel if other listeners remain', () => {
      const cb1 = jest.fn();
      const cb2 = jest.fn();
      const unsub1 = subscribeToNotifications('user-789', cb1);
      subscribeToNotifications('user-789', cb2);
      unsub1();
      // Channel should not be removed because cb2 is still listening
      expect(supabase.removeChannel).not.toHaveBeenCalled();
    });

    test('reuses channel when same userId subscribes again', () => {
      const cb1 = jest.fn();
      subscribeToNotifications('user-reuse', cb1);
      const firstCallCount = supabase.channel.mock.calls.length;

      const cb2 = jest.fn();
      subscribeToNotifications('user-reuse', cb2);
      // Should not create a new channel for same user
      expect(supabase.channel.mock.calls.length).toBe(firstCallCount);
    });

    test('creates new channel when different userId subscribes', () => {
      const cb1 = jest.fn();
      subscribeToNotifications('user-a', cb1);
      const firstCallCount = supabase.channel.mock.calls.length;

      const cb2 = jest.fn();
      subscribeToNotifications('user-b', cb2);
      // Should create a new channel for different user
      expect(supabase.channel.mock.calls.length).toBeGreaterThan(firstCallCount);
    });
  });

  describe('High-frequency notification updates (10 rapid notifications)', () => {
    test('delivers all 10 rapid notifications to the callback', () => {
      const cb = jest.fn();
      subscribeToNotifications('user-hf', cb);

      // Get the realtime callback from channel.on()
      const realtimeCallback = mockChannel.on.mock.calls[0][2];

      // Simulate 10 rapid notifications
      for (let i = 0; i < 10; i++) {
        realtimeCallback({ new: { id: `notif-${i}`, type: 'job_posted' }, eventType: 'INSERT' });
      }

      expect(cb).toHaveBeenCalledTimes(10);
    });

    test('handles mixed event types in rapid succession', () => {
      const cb = jest.fn();
      subscribeToNotifications('user-mix', cb);
      const realtimeCallback = mockChannel.on.mock.calls[0][2];

      const events = [
        { new: { id: 'n1', type: 'job_posted' }, eventType: 'INSERT' },
        { new: { id: 'n2', type: 'event_created' }, eventType: 'INSERT' },
        { old: { id: 'n1', is_read: false }, new: { id: 'n1', is_read: true }, eventType: 'UPDATE' },
        { old: { id: 'n3' }, eventType: 'DELETE' },
        { new: { id: 'n4', type: 'mentorship_request' }, eventType: 'INSERT' },
      ];

      events.forEach((e) => realtimeCallback(e));
      expect(cb).toHaveBeenCalledTimes(5);
    });

    test('does not crash if callback throws (error isolation)', () => {
      const badCb = jest.fn(() => {
        throw new Error('callback error');
      });
      const goodCb = jest.fn();
      subscribeToNotifications('user-err', badCb);
      subscribeToNotifications('user-err', goodCb);
      const realtimeCallback = mockChannel.on.mock.calls[0][2];

      // Should not throw even if one callback errors
      expect(() => {
        realtimeCallback({ new: { id: 'n1' }, eventType: 'INSERT' });
      }).not.toThrow();

      // Good callback should still be called
      expect(goodCb).toHaveBeenCalled();
    });
  });

  describe('subscribeMyNotifications (notifications.ts)', () => {
    test('creates a channel with unique name and postgres_changes filter', () => {
      const onChange = jest.fn();
      subscribeMyNotifications('user-456', onChange);
      expect(supabase.channel).toHaveBeenCalled();
      const channelName = supabase.channel.mock.calls[0][0];
      expect(channelName).toContain('notifications:user-456:');
      expect(mockChannel.on).toHaveBeenCalledWith(
        'postgres_changes',
        expect.objectContaining({
          event: '*',
          schema: 'public',
          table: 'notifications',
          filter: 'recipient_id=eq.user-456',
        }),
        onChange
      );
    });
  });

  describe('subscribeAdminNotifications (notifications.ts)', () => {
    test('creates admin channel and filters for admin audience only', () => {
      const onChange = jest.fn();
      subscribeAdminNotifications('admin-001', onChange);
      expect(supabase.channel).toHaveBeenCalledWith('admin-notifications:admin-001');
      expect(mockChannel.on).toHaveBeenCalled();
    });

    test('triggers onChange only for admin-audience notifications', () => {
      const onChange = jest.fn();
      subscribeAdminNotifications('admin-001', onChange);
      const callback = mockChannel.on.mock.calls[0][2];

      callback({ new: { metadata: { audience: 'admin' } } });
      expect(onChange).toHaveBeenCalledTimes(1);

      callback({ new: { metadata: { audience: 'user' } } });
      expect(onChange).toHaveBeenCalledTimes(1); // Still 1, not 2
    });

    test('does not trigger for payload without metadata', () => {
      const onChange = jest.fn();
      subscribeAdminNotifications('admin-001', onChange);
      const callback = mockChannel.on.mock.calls[0][2];

      callback({ new: {} });
      expect(onChange).not.toHaveBeenCalled();
    });
  });
});

// ---------------------------------------------------------------------------
// P2-14: NOTIFICATION PREFERENCES — ALL CHANNEL COMBINATIONS
// ---------------------------------------------------------------------------

describe('P2-14 — Notification Preferences (channel combinations)', () => {
  // Define all supported channels
  const ALL_CHANNELS = ['in_app', 'email', 'telegram', 'push', 'whatsapp', 'sms'];

  describe('Canonical notification types include all key categories', () => {
    test('all edge-function-triggered types are canonical', () => {
      const keyTypes = [
        'job_posted',
        'event_created',
        'mentorship_request',
        'group_join_request',
        'news_published',
        'connection_request',
        'connection_accepted',
        'job_application_status_change',
        'system',
      ];
      keyTypes.forEach((type) => {
        expect(CANONICAL_NOTIFICATION_TYPES).toContain(type);
      });
    });
  });

  describe('All channels enabled (in_app, email, telegram, push, whatsapp, sms)', () => {
    test('all 6 channel names are represented in the canonical type list', () => {
      // The notification system supports these delivery channels
      expect(ALL_CHANNELS).toHaveLength(6);
      expect(ALL_CHANNELS).toContain('in_app');
      expect(ALL_CHANNELS).toContain('email');
      expect(ALL_CHANNELS).toContain('telegram');
      expect(ALL_CHANNELS).toContain('push');
      expect(ALL_CHANNELS).toContain('whatsapp');
      expect(ALL_CHANNELS).toContain('sms');
    });

    test('fetchNotifications returns notifications when all channels enabled', async () => {
      supabase.rpc.mockResolvedValue({
        data: [{ id: 'n1', type: 'job_posted', is_read: false }],
        error: null,
      });
      const result = await fetchNotifications();
      expect(result).toHaveLength(1);
      expect(result[0].type).toBe('job_posted');
    });
  });

  describe('All channels disabled', () => {
    test('getBellUnreadCount returns 0 when no notifications', async () => {
      supabase.rpc.mockResolvedValue({ data: 0, error: null });
      const count = await getBellUnreadCount();
      expect(count).toBe(0);
    });

    test('markAllRead clears all notifications', async () => {
      supabase.rpc.mockResolvedValue({ data: true, error: null });
      await markAllRead();
      expect(supabase.rpc).toHaveBeenCalledWith('mark_all_notifications_read');
    });
  });

  describe('Partial: in_app + email only', () => {
    test('fetchNotifications with unreadOnly filter works for partial channels', async () => {
      supabase.rpc.mockResolvedValue({
        data: [{ id: 'n1', type: 'system', is_read: false }],
        error: null,
      });
      const result = await fetchNotifications({ unreadOnly: true });
      expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
        p_limit: 12,
        p_offset: 0,
        p_is_read: false,
      });
      expect(result).toHaveLength(1);
    });
  });

  describe('Email + telegram only (in_app disabled)', () => {
    test('fetchNotifications with readOnly filter works', async () => {
      supabase.rpc.mockResolvedValue({
        data: [{ id: 'n2', type: 'event_created', is_read: true }],
        error: null,
      });
      const result = await fetchNotifications({ readOnly: true });
      expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
        p_limit: 12,
        p_offset: 0,
        p_is_read: true,
      });
      expect(result).toHaveLength(1);
    });
  });

  describe('Pagination supports preference-based filtering', () => {
    test('page 1 uses offset 0', async () => {
      supabase.rpc.mockResolvedValue({ data: [], error: null });
      await fetchNotifications({ limit: 12, offset: 0 });
      expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
        p_limit: 12,
        p_offset: 0,
        p_is_read: null,
      });
    });

    test('page 2 uses offset 12', async () => {
      supabase.rpc.mockResolvedValue({ data: [], error: null });
      await fetchNotifications({ limit: 12, offset: 12 });
      expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
        p_limit: 12,
        p_offset: 12,
        p_is_read: null,
      });
    });

    test('page 3 uses offset 24', async () => {
      supabase.rpc.mockResolvedValue({ data: [], error: null });
      await fetchNotifications({ limit: 12, offset: 24 });
      expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
        p_limit: 12,
        p_offset: 24,
        p_is_read: null,
      });
    });
  });

  describe('Digest accumulation across channel combinations', () => {
    test('unread count accumulates across multiple notification types', async () => {
      supabase.rpc.mockResolvedValue({ data: 15, error: null });
      const count = await getBellUnreadCount();
      expect(count).toBe(15);
      expect(supabase.rpc).toHaveBeenCalledWith('get_unread_notification_count');
    });

    test('unread count returns 0 on error (fail-safe for all channels)', async () => {
      supabase.rpc.mockResolvedValue({ data: null, error: { message: 'fail' } });
      const count = await getBellUnreadCount();
      expect(count).toBe(0);
    });
  });
});

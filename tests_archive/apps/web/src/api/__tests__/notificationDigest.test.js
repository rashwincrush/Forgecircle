/**
 * Notification Digest — Unit Tests
 * P0-5: Notification digest accumulation not tested
 * @QAEngineer
 *
 * Verifies:
 * - fetchNotifications pagination via get_notifications_paginated RPC
 * - markAllRead, markOneRead, markOneUnread call correct RPCs
 * - Bell unread count via get_unread_notification_count RPC
 * - Digest accumulation (unread count) calls correct RPC
 * - Admin notification fetching from admin_bell_notifications view
 */

import {
  fetchNotifications,
  markAllRead,
  markOneRead,
  markOneUnread,
  getBellUnreadCount,
  fetchAdminNotifications,
  getAdminUnreadCount,
} from '../notifications';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: {
      getUser: jest.fn(),
    },
    from: jest.fn(),
    rpc: jest.fn(),
    channel: jest.fn(),
  },
}));

// Mock withRetry to pass through without retry delays
jest.mock('../../utils/withRetry', () => ({
  withRetry: async (fn) => fn(),
}));

// Mock logger to avoid console noise in tests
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

beforeEach(() => {
  jest.clearAllMocks();
  supabase.auth.getUser.mockResolvedValue({
    data: { user: { id: 'user-1' } },
  });
});

// ---------------------------------------------------------------------------
// fetchNotifications — pagination
// ---------------------------------------------------------------------------

describe('fetchNotifications — pagination', () => {
  it('calls get_notifications_paginated RPC with default limit and offset', async () => {
    const mockNotifs = [
      { id: 'n1', recipient_id: 'user-1', type: 'system', title: 'Test', is_read: false },
    ];
    supabase.rpc.mockResolvedValue({ data: mockNotifs, error: null });

    const result = await fetchNotifications();

    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 0,
      p_is_read: null,
    });
    expect(result).toEqual(mockNotifs);
  });

  it('passes custom offset for pagination', async () => {
    supabase.rpc.mockResolvedValue({ data: [], error: null });

    await fetchNotifications({ offset: 12 });

    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 12,
      p_is_read: null,
    });
  });

  it('caps limit at 12 even if higher value requested', async () => {
    supabase.rpc.mockResolvedValue({ data: [], error: null });

    await fetchNotifications({ limit: 50, offset: 0 });

    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 0,
      p_is_read: null,
    });
  });

  it('passes p_is_read=false when unreadOnly is true', async () => {
    supabase.rpc.mockResolvedValue({ data: [], error: null });

    await fetchNotifications({ unreadOnly: true });

    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 0,
      p_is_read: false,
    });
  });

  it('passes p_is_read=true when readOnly is true', async () => {
    supabase.rpc.mockResolvedValue({ data: [], error: null });

    await fetchNotifications({ readOnly: true });

    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 0,
      p_is_read: true,
    });
  });

  it('throws if user is not authenticated', async () => {
    supabase.auth.getUser.mockResolvedValue({ data: { user: null } });

    await expect(fetchNotifications()).rejects.toThrow('Not authenticated');
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Permission denied' },
    });

    await expect(fetchNotifications()).rejects.toMatchObject({ message: 'Permission denied' });
  });

  it('returns empty array when RPC returns null data', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await fetchNotifications();

    expect(result).toEqual([]);
  });
});

// ---------------------------------------------------------------------------
// markAllRead, markOneRead, markOneUnread
// ---------------------------------------------------------------------------

describe('markAllRead', () => {
  it('calls mark_all_notifications_read RPC', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await markAllRead();

    expect(supabase.rpc).toHaveBeenCalledWith('mark_all_notifications_read');
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Permission denied' },
    });

    await expect(markAllRead()).rejects.toMatchObject({ message: 'Permission denied' });
  });
});

describe('markOneRead', () => {
  it('calls mark_notification_read RPC with p_notification_id', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await markOneRead('notif-123');

    expect(supabase.rpc).toHaveBeenCalledWith('mark_notification_read', {
      p_notification_id: 'notif-123',
    });
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Not owner' },
    });

    await expect(markOneRead('notif-999')).rejects.toMatchObject({ message: 'Not owner' });
  });
});

describe('markOneUnread', () => {
  it('calls mark_notification_unread RPC with p_notification_id', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await markOneUnread('notif-456');

    expect(supabase.rpc).toHaveBeenCalledWith('mark_notification_unread', {
      p_notification_id: 'notif-456',
    });
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Not owner' },
    });

    await expect(markOneUnread('notif-999')).rejects.toMatchObject({ message: 'Not owner' });
  });
});

// ---------------------------------------------------------------------------
// Bell unread count (digest accumulation)
// ---------------------------------------------------------------------------

describe('getBellUnreadCount — digest accumulation', () => {
  it('calls get_unread_notification_count RPC', async () => {
    supabase.rpc.mockResolvedValue({ data: 5, error: null });

    const result = await getBellUnreadCount();

    expect(supabase.rpc).toHaveBeenCalledWith('get_unread_notification_count');
    expect(result).toBe(5);
  });

  it('returns 0 when RPC returns an error (graceful degradation)', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Network error' },
    });

    const result = await getBellUnreadCount();

    expect(result).toBe(0);
  });

  it('returns 0 when RPC returns null data', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await getBellUnreadCount();

    expect(result).toBe(0);
  });

  it('returns the count from RPC for digest accumulation', async () => {
    supabase.rpc.mockResolvedValue({ data: 12, error: null });

    const result = await getBellUnreadCount();

    expect(result).toBe(12);
    expect(supabase.rpc).toHaveBeenCalledTimes(1);
  });
});

// ---------------------------------------------------------------------------
// Admin notifications
// ---------------------------------------------------------------------------

describe('fetchAdminNotifications', () => {
  const mockAdminNotifs = [
    { id: 'a1', recipient_id: 'user-1', type: 'system', severity: 'critical', is_read: false },
    { id: 'a2', recipient_id: 'user-1', type: 'alert', severity: 'warning', is_read: true },
  ];

  /**
   * Builds a thenable mock query that supports the chain:
   * from(table).select('*').eq(...).order(...).range(...)[.eq(...)][.eq(...)]
   */
  function buildMockQuery(result) {
    const query = {
      select: jest.fn(() => query),
      eq: jest.fn(() => query),
      order: jest.fn(() => query),
      range: jest.fn(() => query),
      then: (resolve) => resolve(result),
    };
    return query;
  }

  it('fetches admin notifications from admin_bell_notifications view', async () => {
    const query = buildMockQuery({ data: mockAdminNotifs, error: null });
    supabase.from.mockReturnValue(query);

    const result = await fetchAdminNotifications();

    expect(supabase.from).toHaveBeenCalledWith('admin_bell_notifications');
    expect(query.select).toHaveBeenCalledWith('*');
    expect(query.eq).toHaveBeenCalledWith('recipient_id', 'user-1');
    expect(query.order).toHaveBeenCalledWith('created_at', { ascending: false });
    expect(query.range).toHaveBeenCalledWith(0, 11);
    expect(result).toEqual(mockAdminNotifs);
  });

  it('applies offset and limit via range()', async () => {
    const query = buildMockQuery({ data: [], error: null });
    supabase.from.mockReturnValue(query);

    await fetchAdminNotifications({ limit: 5, offset: 10 });

    expect(query.range).toHaveBeenCalledWith(10, 14);
  });

  it('filters by severity when provided', async () => {
    const query = buildMockQuery({ data: [], error: null });
    supabase.from.mockReturnValue(query);

    await fetchAdminNotifications({ severity: 'critical' });

    // eq is called for recipient_id, then severity
    expect(query.eq).toHaveBeenCalledWith('recipient_id', 'user-1');
    expect(query.eq).toHaveBeenCalledWith('severity', 'critical');
  });

  it('filters unread only when unreadOnly is true', async () => {
    const query = buildMockQuery({ data: [], error: null });
    supabase.from.mockReturnValue(query);

    await fetchAdminNotifications({ unreadOnly: true });

    expect(query.eq).toHaveBeenCalledWith('is_read', false);
  });

  it('throws if user is not authenticated', async () => {
    supabase.auth.getUser.mockResolvedValue({ data: { user: null } });

    await expect(fetchAdminNotifications()).rejects.toThrow('Not authenticated');
  });

  it('throws if query returns an error', async () => {
    const query = buildMockQuery({ data: null, error: { message: 'Permission denied' } });
    supabase.from.mockReturnValue(query);

    await expect(fetchAdminNotifications()).rejects.toMatchObject({ message: 'Permission denied' });
  });

  it('returns empty array when data is null', async () => {
    const query = buildMockQuery({ data: null, error: null });
    supabase.from.mockReturnValue(query);

    const result = await fetchAdminNotifications();

    expect(result).toEqual([]);
  });
});

describe('getAdminUnreadCount', () => {
  it('calls get_admin_unread_count RPC', async () => {
    supabase.rpc.mockResolvedValue({ data: 3, error: null });

    const result = await getAdminUnreadCount();

    expect(supabase.rpc).toHaveBeenCalledWith('get_admin_unread_count');
    expect(result).toBe(3);
  });

  it('returns 0 when RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Not admin' },
    });

    const result = await getAdminUnreadCount();

    expect(result).toBe(0);
  });
});

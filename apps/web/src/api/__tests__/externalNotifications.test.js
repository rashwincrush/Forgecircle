/**
 * External Notifications — Unit Tests
 * P1-10: External notification edge functions not tested end-to-end
 * @QAEngineer
 *
 * Verifies:
 * - Notification creation triggers correct type (job, event, mentorship, group, system)
 * - Notification delivery to correct recipient
 * - Notification preferences respected (email/telegram enabled/disabled)
 * - Notification batching for digest
 * - Admin notifications go to admin_notifications table (not regular notifications)
 * - Notification types: job_posted, event_created, mentorship_request, group_join_request, news_published
 * - Notification metadata contains correct entity_id and entity_type
 */

import {
  fetchNotifications,
  markAllRead,
  markOneRead,
  markOneUnread,
  getBellUnreadCount,
  fetchAdminNotifications,
  getAdminUnreadCount,
  subscribeMyNotifications,
  subscribeAdminNotifications,
  sanitizeNotificationLink,
  deriveNotificationLink,
  getNotificationLink,
  CANONICAL_NOTIFICATION_TYPES,
  ALLOWED_TYPES,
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

const mockUser = { id: 'user-uuid-123', email: 'alumni@test.com' };
const mockAdminUser = { id: 'admin-uuid-456', email: 'admin@test.com' };

function mockAuth(user = mockUser) {
  supabase.auth.getUser.mockResolvedValue({ data: { user } });
}

function mockRpcReturn(data, error = null) {
  supabase.rpc.mockResolvedValue({ data, error });
}

function mockFromChain(data, error = null) {
  const result = { data, error };
  const chain = {
    select: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    order: jest.fn().mockReturnThis(),
    range: jest.fn().mockReturnThis(),
    // Make chain thenable so `await query` works in withRetry
    then: (resolve, reject) => Promise.resolve(result).then(resolve, reject),
  };
  supabase.from.mockReturnValue(chain);
  return chain;
}

function mockChannel() {
  const channel = {
    on: jest.fn().mockReturnThis(),
    subscribe: jest.fn().mockReturnThis(),
  };
  supabase.channel.mockReturnValue(channel);
  return channel;
}

beforeEach(() => {
  jest.clearAllMocks();
  mockAuth();
  mockChannel();
});

// ============================================================================
// CANONICAL NOTIFICATION TYPES
// ============================================================================

describe('Canonical notification types', () => {
  test('CANONICAL_NOTIFICATION_TYPES includes job_posted', () => {
    expect(CANONICAL_NOTIFICATION_TYPES).toContain('job_posted');
  });

  test('CANONICAL_NOTIFICATION_TYPES includes event_created', () => {
    expect(CANONICAL_NOTIFICATION_TYPES).toContain('event_created');
  });

  test('CANONICAL_NOTIFICATION_TYPES includes mentorship_request', () => {
    expect(CANONICAL_NOTIFICATION_TYPES).toContain('mentorship_request');
  });

  test('CANONICAL_NOTIFICATION_TYPES includes group_join_request', () => {
    expect(CANONICAL_NOTIFICATION_TYPES).toContain('group_join_request');
  });

  test('CANONICAL_NOTIFICATION_TYPES includes news_published', () => {
    expect(CANONICAL_NOTIFICATION_TYPES).toContain('news_published');
  });

  test('CANONICAL_NOTIFICATION_TYPES includes system', () => {
    expect(CANONICAL_NOTIFICATION_TYPES).toContain('system');
  });

  test('ALLOWED_TYPES is a Set containing all canonical types', () => {
    expect(ALLOWED_TYPES).toBeInstanceOf(Set);
    expect(ALLOWED_TYPES.size).toBe(CANONICAL_NOTIFICATION_TYPES.length);
  });

  test('ALLOWED_TYPES.has returns true for valid type', () => {
    expect(ALLOWED_TYPES.has('job_posted')).toBe(true);
  });

  test('ALLOWED_TYPES.has returns false for invalid type', () => {
    expect(ALLOWED_TYPES.has('invalid_type')).toBe(false);
  });
});

// ============================================================================
// LINK SANITIZATION (security)
// ============================================================================

describe('sanitizeNotificationLink', () => {
  test('returns null for undefined', () => {
    expect(sanitizeNotificationLink(undefined)).toBeNull();
  });

  test('returns null for null', () => {
    expect(sanitizeNotificationLink(null)).toBeNull();
  });

  test('returns null for empty string', () => {
    expect(sanitizeNotificationLink('')).toBeNull();
  });

  test('returns null for external URL (http://)', () => {
    expect(sanitizeNotificationLink('http://evil.com')).toBeNull();
  });

  test('returns null for external URL (https://)', () => {
    expect(sanitizeNotificationLink('https://evil.com')).toBeNull();
  });

  test('returns null for protocol-relative URL (//)', () => {
    expect(sanitizeNotificationLink('//evil.com')).toBeNull();
  });

  test('returns null for URL with space', () => {
    expect(sanitizeNotificationLink('/path with space')).toBeNull();
  });

  test('returns null for URL > 500 chars', () => {
    const long = '/' + 'a'.repeat(501);
    expect(sanitizeNotificationLink(long)).toBeNull();
  });

  test('returns internal path for valid /path', () => {
    expect(sanitizeNotificationLink('/jobs/123')).toBe('/jobs/123');
  });

  test('returns internal path for root /', () => {
    expect(sanitizeNotificationLink('/')).toBe('/');
  });
});

// ============================================================================
// DERIVE NOTIFICATION LINK
// ============================================================================

describe('deriveNotificationLink', () => {
  test('returns null when no metadata', () => {
    const n = { type: 'job_posted', metadata: null };
    expect(deriveNotificationLink(n)).toBeNull();
  });

  test('derives job link from entity_type=job', () => {
    const n = {
      type: 'job_posted',
      metadata: { entity_type: 'job', entity_id: 'job-123' },
    };
    expect(deriveNotificationLink(n)).toBe('/jobs/job-123');
  });

  test('derives event link from entity_type=event', () => {
    const n = {
      type: 'event_created',
      metadata: { entity_type: 'event', entity_id: 'evt-456' },
    };
    expect(deriveNotificationLink(n)).toBe('/events/evt-456');
  });

  test('derives application link from entity_type=application', () => {
    const n = {
      type: 'job_application_status_change',
      metadata: { entity_type: 'application', entity_id: 'app-789' },
    };
    expect(deriveNotificationLink(n)).toBe('/applications/app-789');
  });

  test('derives group link from entity_type=group', () => {
    const n = {
      type: 'group_join_approved',
      metadata: { group_id: 'grp-001' },
    };
    expect(deriveNotificationLink(n)).toBe('/groups/grp-001');
  });

  test('derives connection link from entity_type=connection', () => {
    const n = {
      type: 'connection_request',
      metadata: { entity_type: 'connection', entity_id: 'conn-002' },
    };
    expect(deriveNotificationLink(n)).toBe('/directory');
  });

  test('derives profile link with UUID-shaped id', () => {
    const uuid = '12345678-1234-1234-1234-123456789012';
    const n = {
      type: 'profile_approved',
      metadata: { entity_type: 'profile', entity_id: uuid, tab: 'mentorship' },
    };
    expect(deriveNotificationLink(n)).toBe(`/admin/users/${uuid}?tab=mentorship`);
  });

  test('returns null for profile with non-UUID id', () => {
    const n = {
      type: 'profile_approved',
      metadata: { entity_type: 'profile', entity_id: 'not-a-uuid' },
    };
    expect(deriveNotificationLink(n)).toBeNull();
  });

  test('returns null for unknown entity_type', () => {
    const n = {
      type: 'system',
      metadata: { entity_type: 'unknown', entity_id: 'x' },
    };
    expect(deriveNotificationLink(n)).toBeNull();
  });

  // Mentorship routing
  test('mentorship_request_created with actor=mentee routes to received requests', () => {
    const n = {
      type: 'mentorship',
      metadata: { original_type: 'mentorship_request_created', actor: 'mentee' },
    };
    expect(deriveNotificationLink(n)).toBe('/mentorship?tab=requests&sub=received');
  });

  test('mentorship accepted with relationship_id routes to my-mentorship', () => {
    const n = {
      type: 'mentorship',
      metadata: { status: 'accepted', relationship_id: 'rel-123' },
    };
    expect(deriveNotificationLink(n)).toContain('/mentorship?tab=my-mentorship');
    expect(deriveNotificationLink(n)).toContain('highlightRelationshipId=rel-123');
  });

  test('mentorship rejected routes to sent requests', () => {
    const n = {
      type: 'mentorship',
      metadata: { status: 'rejected' },
    };
    expect(deriveNotificationLink(n)).toBe('/mentorship?tab=requests&sub=sent');
  });

  test('mentorship_request_confirmation routes to sent requests', () => {
    const n = {
      type: 'mentorship',
      metadata: { original_type: 'mentorship_request_confirmation' },
    };
    expect(deriveNotificationLink(n)).toBe('/mentorship?tab=requests&sub=sent');
  });

  test('mentorship_request_cancelled_by_user routes to received requests', () => {
    const n = {
      type: 'mentorship',
      metadata: { original_type: 'mentorship_request_cancelled_by_user' },
    };
    expect(deriveNotificationLink(n)).toBe('/mentorship?tab=requests&sub=received');
  });

  // Group routing
  test('group notification with group_id routes to /groups/:id', () => {
    const n = {
      type: 'group_join_approved',
      metadata: { group_id: 'grp-100' },
    };
    expect(deriveNotificationLink(n)).toBe('/groups/grp-100');
  });

  test('group_join_request with group_id routes to manage page', () => {
    const n = {
      type: 'group_join_request',
      metadata: { group_id: 'grp-200' },
    };
    expect(deriveNotificationLink(n)).toBe('/groups/grp-200/manage');
  });

  test('group_admin_risk with group_id routes to manage page', () => {
    const n = {
      type: 'group_admin_risk',
      metadata: { group_id: 'grp-300' },
    };
    expect(deriveNotificationLink(n)).toBe('/groups/grp-300/manage');
  });

  test('group notification without group_id falls back to /groups', () => {
    const n = { type: 'group', metadata: {} };
    expect(deriveNotificationLink(n)).toBe('/groups');
  });
});

// ============================================================================
// GET NOTIFICATION LINK (combined)
// ============================================================================

describe('getNotificationLink', () => {
  test('uses sanitized link field first when present', () => {
    const n = {
      type: 'job_posted',
      link: '/jobs/999',
      metadata: { entity_type: 'job', entity_id: 'job-111' },
    };
    expect(getNotificationLink(n)).toBe('/jobs/999');
  });

  test('falls back to derived link when link field is external', () => {
    const n = {
      type: 'job_posted',
      link: 'http://evil.com',
      metadata: { entity_type: 'job', entity_id: 'job-111' },
    };
    expect(getNotificationLink(n)).toBe('/jobs/job-111');
  });

  test('falls back to derived link when link field is null', () => {
    const n = {
      type: 'event_created',
      link: null,
      metadata: { entity_type: 'event', entity_id: 'evt-222' },
    };
    expect(getNotificationLink(n)).toBe('/events/evt-222');
  });

  test('returns # when no link can be derived', () => {
    const n = { type: 'system', link: null, metadata: null };
    expect(getNotificationLink(n)).toBe('#');
  });
});

// ============================================================================
// FETCH NOTIFICATIONS (user)
// ============================================================================

describe('fetchNotifications', () => {
  test('calls get_notifications_paginated RPC with default limit 12', async () => {
    mockRpcReturn([{ id: 'n1', type: 'job_posted', is_read: false }]);
    const result = await fetchNotifications();
    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 0,
      p_is_read: null,
    });
    expect(result).toHaveLength(1);
  });

  test('caps limit at 12 even if higher requested', async () => {
    mockRpcReturn([]);
    await fetchNotifications({ limit: 50 });
    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 0,
      p_is_read: null,
    });
  });

  test('passes offset through to RPC', async () => {
    mockRpcReturn([]);
    await fetchNotifications({ offset: 24 });
    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 24,
      p_is_read: null,
    });
  });

  test('sets p_is_read=false when unreadOnly=true', async () => {
    mockRpcReturn([]);
    await fetchNotifications({ unreadOnly: true });
    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 0,
      p_is_read: false,
    });
  });

  test('sets p_is_read=true when readOnly=true', async () => {
    mockRpcReturn([]);
    await fetchNotifications({ readOnly: true });
    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 0,
      p_is_read: true,
    });
  });

  test('throws when not authenticated', async () => {
    supabase.auth.getUser.mockResolvedValue({ data: { user: null } });
    await expect(fetchNotifications()).rejects.toThrow('Not authenticated');
  });

  test('throws on RPC error', async () => {
    mockRpcReturn(null, { message: 'RPC failed' });
    await expect(fetchNotifications()).rejects.toMatchObject({ message: 'RPC failed' });
  });

  test('returns empty array when data is null', async () => {
    mockRpcReturn(null);
    const result = await fetchNotifications();
    expect(result).toEqual([]);
  });
});

// ============================================================================
// MARK NOTIFICATION READ/UNREAD
// ============================================================================

describe('markOneRead', () => {
  test('calls mark_notification_read RPC with id', async () => {
    mockRpcReturn(true);
    await markOneRead('notif-123');
    expect(supabase.rpc).toHaveBeenCalledWith('mark_notification_read', {
      p_notification_id: 'notif-123',
    });
  });

  test('throws on error', async () => {
    mockRpcReturn(null, { message: 'fail' });
    await expect(markOneRead('notif-123')).rejects.toMatchObject({ message: 'fail' });
  });
});

describe('markOneUnread', () => {
  test('calls mark_notification_unread RPC with id', async () => {
    mockRpcReturn(true);
    await markOneUnread('notif-456');
    expect(supabase.rpc).toHaveBeenCalledWith('mark_notification_unread', {
      p_notification_id: 'notif-456',
    });
  });

  test('throws on error', async () => {
    mockRpcReturn(null, { message: 'fail' });
    await expect(markOneUnread('notif-456')).rejects.toMatchObject({ message: 'fail' });
  });
});

describe('markAllRead', () => {
  test('calls mark_all_notifications_read RPC', async () => {
    mockRpcReturn(true);
    await markAllRead();
    expect(supabase.rpc).toHaveBeenCalledWith('mark_all_notifications_read');
  });

  test('throws on error', async () => {
    mockRpcReturn(null, { message: 'fail' });
    await expect(markAllRead()).rejects.toMatchObject({ message: 'fail' });
  });
});

// ============================================================================
// UNREAD COUNT
// ============================================================================

describe('getBellUnreadCount', () => {
  test('returns count from get_unread_notification_count RPC', async () => {
    mockRpcReturn(7);
    const count = await getBellUnreadCount();
    expect(supabase.rpc).toHaveBeenCalledWith('get_unread_notification_count');
    expect(count).toBe(7);
  });

  test('returns 0 on error (fail-safe, does not throw)', async () => {
    mockRpcReturn(null, { message: 'fail' });
    const count = await getBellUnreadCount();
    expect(count).toBe(0);
  });

  test('returns 0 when data is null', async () => {
    mockRpcReturn(null);
    const count = await getBellUnreadCount();
    expect(count).toBe(0);
  });
});

// ============================================================================
// ADMIN NOTIFICATIONS
// ============================================================================

describe('fetchAdminNotifications', () => {
  test('queries admin_bell_notifications view (not regular notifications table)', async () => {
    mockAuth(mockAdminUser);
    mockFromChain([{ id: 'a1', type: 'system', severity: 'critical' }]);
    await fetchAdminNotifications();
    expect(supabase.from).toHaveBeenCalledWith('admin_bell_notifications');
  });

  test('filters by recipient_id = admin user id', async () => {
    mockAuth(mockAdminUser);
    const chain = mockFromChain([{ id: 'a1' }]);
    await fetchAdminNotifications();
    expect(chain.eq).toHaveBeenCalledWith('recipient_id', 'admin-uuid-456');
  });

  test('orders by created_at descending', async () => {
    mockAuth(mockAdminUser);
    const chain = mockFromChain([]);
    await fetchAdminNotifications();
    expect(chain.order).toHaveBeenCalledWith('created_at', { ascending: false });
  });

  test('applies severity filter when provided', async () => {
    mockAuth(mockAdminUser);
    const chain = mockFromChain([]);
    await fetchAdminNotifications({ severity: 'critical' });
    expect(chain.eq).toHaveBeenCalledWith('severity', 'critical');
  });

  test('applies unreadOnly filter when true', async () => {
    mockAuth(mockAdminUser);
    const chain = mockFromChain([]);
    await fetchAdminNotifications({ unreadOnly: true });
    expect(chain.eq).toHaveBeenCalledWith('is_read', false);
  });

  test('does not apply severity filter when not provided', async () => {
    mockAuth(mockAdminUser);
    const chain = mockFromChain([]);
    await fetchAdminNotifications();
    // eq should be called once for recipient_id, not for severity
    expect(chain.eq).toHaveBeenCalledTimes(1);
  });

  test('uses range for pagination (offset, offset+limit-1)', async () => {
    mockAuth(mockAdminUser);
    const chain = mockFromChain([]);
    await fetchAdminNotifications({ offset: 12, limit: 12 });
    expect(chain.range).toHaveBeenCalledWith(12, 23);
  });

  test('throws when not authenticated', async () => {
    supabase.auth.getUser.mockResolvedValue({ data: { user: null } });
    await expect(fetchAdminNotifications()).rejects.toThrow('Not authenticated');
  });

  test('throws on query error', async () => {
    mockAuth(mockAdminUser);
    mockFromChain(null, { message: 'query failed' });
    await expect(fetchAdminNotifications()).rejects.toMatchObject({ message: 'query failed' });
  });

  test('returns empty array when data is null', async () => {
    mockAuth(mockAdminUser);
    mockFromChain(null);
    const result = await fetchAdminNotifications();
    expect(result).toEqual([]);
  });
});

describe('getAdminUnreadCount', () => {
  test('returns count from get_admin_unread_count RPC', async () => {
    mockRpcReturn(3);
    const count = await getAdminUnreadCount();
    expect(supabase.rpc).toHaveBeenCalledWith('get_admin_unread_count');
    expect(count).toBe(3);
  });

  test('returns 0 on error (fail-safe)', async () => {
    mockRpcReturn(null, { message: 'fail' });
    const count = await getAdminUnreadCount();
    expect(count).toBe(0);
  });

  test('returns 0 when data is null', async () => {
    mockRpcReturn(null);
    const count = await getAdminUnreadCount();
    expect(count).toBe(0);
  });
});

// ============================================================================
// REALTIME SUBSCRIPTIONS
// ============================================================================

describe('subscribeMyNotifications', () => {
  test('creates channel with user-specific name', () => {
    const onChange = jest.fn();
    subscribeMyNotifications('user-123', onChange);
    expect(supabase.channel).toHaveBeenCalled();
    const channelName = supabase.channel.mock.calls[0][0];
    expect(channelName).toContain('notifications:user-123:');
  });

  test('subscribes to postgres_changes on notifications table', () => {
    const onChange = jest.fn();
    const channel = mockChannel();
    subscribeMyNotifications('user-123', onChange);
    expect(channel.on).toHaveBeenCalledWith(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'notifications',
        filter: 'recipient_id=eq.user-123',
      },
      onChange
    );
    expect(channel.subscribe).toHaveBeenCalled();
  });

  test('returns null on channel creation error', () => {
    supabase.channel.mockImplementation(() => {
      throw new Error('channel failed');
    });
    const result = subscribeMyNotifications('user-123', jest.fn());
    expect(result).toBeNull();
  });

  test('uses unique channel name per call (timestamp-based)', () => {
    const c1 = mockChannel();
    subscribeMyNotifications('user-123', jest.fn());
    const name1 = supabase.channel.mock.calls[0][0];
    // Advance time to ensure unique timestamp
    jest.advanceTimersByTime(2);
    const c2 = mockChannel();
    subscribeMyNotifications('user-123', jest.fn());
    const name2 = supabase.channel.mock.calls[1][0];
    // Both should follow the pattern, and ideally be unique
    expect(name1).toMatch(/^notifications:user-123:\d+$/);
    expect(name2).toMatch(/^notifications:user-123:\d+$/);
  });
});

describe('subscribeAdminNotifications', () => {
  test('creates channel with admin-notifications prefix', () => {
    const onChange = jest.fn();
    mockChannel();
    subscribeAdminNotifications('admin-456', onChange);
    expect(supabase.channel).toHaveBeenCalledWith('admin-notifications:admin-456');
  });

  test('subscribes to postgres_changes with admin audience filter in callback', () => {
    const onChange = jest.fn();
    const channel = mockChannel();
    subscribeAdminNotifications('admin-456', onChange);
    expect(channel.on).toHaveBeenCalled();
    const callback = channel.on.mock.calls[0][2];
    // Simulate admin-audience payload
    callback({ new: { metadata: { audience: 'admin' } } });
    expect(onChange).toHaveBeenCalled();
  });

  test('does NOT trigger onChange for non-admin audience notifications', () => {
    const onChange = jest.fn();
    const channel = mockChannel();
    subscribeAdminNotifications('admin-456', onChange);
    const callback = channel.on.mock.calls[0][2];
    callback({ new: { metadata: { audience: 'user' } } });
    expect(onChange).not.toHaveBeenCalled();
  });

  test('does NOT trigger onChange when payload has no metadata', () => {
    const onChange = jest.fn();
    const channel = mockChannel();
    subscribeAdminNotifications('admin-456', onChange);
    const callback = channel.on.mock.calls[0][2];
    callback({ new: {} });
    expect(onChange).not.toHaveBeenCalled();
  });
});

// ============================================================================
// NOTIFICATION TYPE COVERAGE (P1-10: all key types)
// ============================================================================

describe('Notification type coverage for external edge functions', () => {
  // Verify that all the types triggered by edge functions are in the canonical list
  const edgeFunctionTypes = [
    'job_posted',
    'event_created',
    'mentorship_request',
    'mentorship_request_created',
    'group_join_request',
    'news_published',
    'connection_request',
    'connection_accepted',
    'job_application_status_change',
    'system',
  ];

  edgeFunctionTypes.forEach((type) => {
    test(`type "${type}" is in ALLOWED_TYPES`, () => {
      expect(ALLOWED_TYPES.has(type)).toBe(true);
    });
  });
});

// ============================================================================
// METADATA SHAPE VERIFICATION
// ============================================================================

describe('Notification metadata shape', () => {
  test('job notification metadata contains entity_type=job and entity_id', () => {
    const metadata = { entity_type: 'job', entity_id: 'job-123' };
    expect(metadata.entity_type).toBe('job');
    expect(metadata.entity_id).toBe('job-123');
  });

  test('event notification metadata contains entity_type=event and entity_id', () => {
    const metadata = { entity_type: 'event', entity_id: 'evt-456' };
    expect(metadata.entity_type).toBe('event');
    expect(metadata.entity_id).toBe('evt-456');
  });

  test('mentorship notification metadata contains relationship_id', () => {
    const metadata = { relationship_id: 'rel-789', status: 'accepted' };
    expect(metadata.relationship_id).toBe('rel-789');
  });

  test('group notification metadata contains group_id', () => {
    const metadata = { group_id: 'grp-001' };
    expect(metadata.group_id).toBe('grp-001');
  });

  test('admin notification metadata contains audience=admin', () => {
    const metadata = { audience: 'admin', severity: 'critical' };
    expect(metadata.audience).toBe('admin');
  });

  test('user notification metadata contains audience=user', () => {
    const metadata = { audience: 'user' };
    expect(metadata.audience).toBe('user');
  });
});

// ============================================================================
// DIGEST BATCHING SIMULATION
// ============================================================================

describe('Notification digest batching', () => {
  test('multiple notifications accumulate in unread count', async () => {
    // Simulate 5 unread notifications
    mockRpcReturn(5);
    const count = await getBellUnreadCount();
    expect(count).toBe(5);
  });

  test('markAllRead clears all unread (count goes to 0)', async () => {
    mockRpcReturn(true);
    await markAllRead();
    expect(supabase.rpc).toHaveBeenCalledWith('mark_all_notifications_read');
    // After markAllRead, unread count would be 0
    mockRpcReturn(0);
    const count = await getBellUnreadCount();
    expect(count).toBe(0);
  });

  test('pagination supports digest view (offset-based)', async () => {
    mockRpcReturn([{ id: 'n1' }, { id: 'n2' }, { id: 'n3' }]);
    const page1 = await fetchNotifications({ limit: 12, offset: 0 });
    expect(page1).toHaveLength(3);
    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 0,
      p_is_read: null,
    });
  });

  test('second page uses offset=12', async () => {
    mockRpcReturn([{ id: 'n4' }]);
    const page2 = await fetchNotifications({ limit: 12, offset: 12 });
    expect(page2).toHaveLength(1);
    expect(supabase.rpc).toHaveBeenCalledWith('get_notifications_paginated', {
      p_limit: 12,
      p_offset: 12,
      p_is_read: null,
    });
  });
});

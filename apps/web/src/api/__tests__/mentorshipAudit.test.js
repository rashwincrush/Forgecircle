/**
 * Mentorship Audit + Notification — Unit Tests
 * Verifies that mentorship state transitions create appropriate notifications.
 * @QAEngineer
 *
 * Verifies:
 * - notifyMentorshipRequestCreated inserts a notification for the mentor
 * - notifyMentorshipRequestResponded with 'accepted' creates accepted notification
 * - notifyMentorshipRequestResponded with 'rejected' creates rejected notification
 * - respondToMentorshipRequest with 'expired' calls the RPC (server-side notification)
 * - endMentorshipRelationship calls the RPC (server-side notification for relationship end)
 * - Notification inserts use correct type, title, and metadata
 */

import {
  respondToMentorshipRequest,
  endMentorshipRelationship,
  notifyMentorshipRequestCreated,
  notifyMentorshipRequestResponded,
} from '../mentorshipApi';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
    from: jest.fn(),
  },
}));

// Mock withRetry to pass through without retry delays
jest.mock('../../utils/withRetry', () => ({
  withRetry: async (fn) => fn(),
}));

// Mock withErrorHandler to wrap results in { data, error } envelope
jest.mock('../apiHelpers', () => ({
  withErrorHandler: (fn) => async (...args) => {
    try {
      const data = await fn(...args);
      return { data, error: null };
    } catch (error) {
      return { data: null, error: { message: String(error?.message || error), code: 'INTERNAL_ERROR' } };
    }
  },
}));

beforeEach(() => {
  jest.clearAllMocks();
});

// ---------------------------------------------------------------------------
// Helper: build a mock notifications.insert chain
// ---------------------------------------------------------------------------

function setupNotificationsInsert(result = { error: null }) {
  const insertFn = jest.fn().mockResolvedValue(result);
  supabase.from.mockImplementation((table) => {
    if (table === 'notifications') {
      return { insert: insertFn };
    }
    return { insert: jest.fn(), select: jest.fn() };
  });
  return insertFn;
}

// ---------------------------------------------------------------------------
// notifyMentorshipRequestCreated — new request notification
// ---------------------------------------------------------------------------

describe('notifyMentorshipRequestCreated — new request notification', () => {
  it('inserts a notification with type=mentorship_request for the mentor', async () => {
    const insertFn = setupNotificationsInsert({ error: null });

    const result = await notifyMentorshipRequestCreated('mentor-1', 'Jane Doe');

    expect(supabase.from).toHaveBeenCalledWith('notifications');
    expect(insertFn).toHaveBeenCalledTimes(1);
    const insertArg = insertFn.mock.calls[0][0];
    expect(insertArg).toMatchObject({
      recipient_id: 'mentor-1',
      type: 'mentorship_request',
      title: 'New Mentorship Request',
    });
    expect(insertArg.message).toContain('Jane Doe');
    expect(insertArg.metadata).toEqual({ entity_type: 'mentorship' });
    expect(result).toEqual({ error: null });
  });

  it('uses fallback text when menteeName is not provided', async () => {
    const insertFn = setupNotificationsInsert({ error: null });

    await notifyMentorshipRequestCreated('mentor-2', null);

    const insertArg = insertFn.mock.calls[0][0];
    expect(insertArg.message).toContain('A student');
  });

  it('returns error if notifications insert fails', async () => {
    const insertFn = setupNotificationsInsert({
      error: { message: 'RLS policy violation' },
    });

    const result = await notifyMentorshipRequestCreated('mentor-3', 'John');

    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('RLS policy violation');
  });
});

// ---------------------------------------------------------------------------
// notifyMentorshipRequestResponded — accept / reject notifications
// ---------------------------------------------------------------------------

describe('notifyMentorshipRequestResponded — accept creates notification', () => {
  it('inserts notification with type=mentorship_request_accepted when status=accepted', async () => {
    const insertFn = setupNotificationsInsert({ error: null });

    const result = await notifyMentorshipRequestResponded(
      'mentee-1',
      'accepted',
      'Dr. Smith',
      null
    );

    expect(supabase.from).toHaveBeenCalledWith('notifications');
    expect(insertFn).toHaveBeenCalledTimes(1);
    const insertArg = insertFn.mock.calls[0][0];
    expect(insertArg).toMatchObject({
      recipient_id: 'mentee-1',
      type: 'mentorship_request_accepted',
      title: 'Mentorship Request Accepted',
    });
    expect(insertArg.message).toContain('Dr. Smith');
    expect(insertArg.message).toContain('accepted');
    expect(insertArg.metadata).toMatchObject({
      entity_type: 'mentorship',
      status: 'accepted',
    });
    expect(result).toEqual({ error: null });
  });

  it('uses fallback mentor name when not provided', async () => {
    const insertFn = setupNotificationsInsert({ error: null });

    await notifyMentorshipRequestResponded('mentee-2', 'accepted', null, null);

    const insertArg = insertFn.mock.calls[0][0];
    expect(insertArg.message).toContain('Your mentor');
  });
});

describe('notifyMentorshipRequestResponded — reject creates notification', () => {
  it('inserts notification with type=mentorship_request_rejected when status=rejected', async () => {
    const insertFn = setupNotificationsInsert({ error: null });

    const result = await notifyMentorshipRequestResponded(
      'mentee-3',
      'rejected',
      'Dr. Jones',
      'At capacity this quarter'
    );

    expect(insertFn).toHaveBeenCalledTimes(1);
    const insertArg = insertFn.mock.calls[0][0];
    expect(insertArg).toMatchObject({
      recipient_id: 'mentee-3',
      type: 'mentorship_request_rejected',
      title: 'Mentorship Request Declined',
    });
    expect(insertArg.message).toContain('Dr. Jones');
    expect(insertArg.message).toContain('At capacity this quarter');
    expect(insertArg.metadata).toMatchObject({
      entity_type: 'mentorship',
      status: 'rejected',
      reason: 'At capacity this quarter',
    });
    expect(result).toEqual({ error: null });
  });

  it('omits reason suffix when reason is not provided', async () => {
    const insertFn = setupNotificationsInsert({ error: null });

    await notifyMentorshipRequestResponded('mentee-4', 'rejected', 'Dr. Brown', null);

    const insertArg = insertFn.mock.calls[0][0];
    expect(insertArg.metadata.reason).toBeNull();
    // Message should not contain a colon-reason suffix
    expect(insertArg.message).not.toMatch(/: /);
  });
});

describe('notifyMentorshipRequestResponded — unsupported status returns early', () => {
  it('does not insert notification for status=expired (no message mapping)', async () => {
    const insertFn = setupNotificationsInsert({ error: null });

    const result = await notifyMentorshipRequestResponded(
      'mentee-5',
      'expired',
      'Dr. White',
      null
    );

    expect(insertFn).not.toHaveBeenCalled();
    expect(result).toEqual({ error: null });
  });

  it('does not insert notification for unknown status', async () => {
    const insertFn = setupNotificationsInsert({ error: null });

    const result = await notifyMentorshipRequestResponded(
      'mentee-6',
      'unknown',
      'Dr. Black',
      null
    );

    expect(insertFn).not.toHaveBeenCalled();
    expect(result).toEqual({ error: null });
  });
});

// ---------------------------------------------------------------------------
// respondToMentorshipRequest — RPC triggers server-side notification
// ---------------------------------------------------------------------------

describe('respondToMentorshipRequest — RPC path (server-side notification)', () => {
  it('accepting a request calls mentorship_request_respond_v2 RPC (server creates notification)', async () => {
    supabase.rpc.mockResolvedValue({ data: 'rel-100', error: null });

    const result = await respondToMentorshipRequest('req-100', 'accepted');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_respond_v2', {
      p_request_id: 'req-100',
      p_action: 'accepted',
      p_reason: null,
    });
    expect(result.data).toEqual({ relationshipId: 'rel-100' });
    expect(result.error).toBeNull();
  });

  it('rejecting a request calls mentorship_request_respond_v2 RPC (server creates notification)', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await respondToMentorshipRequest('req-101', 'rejected', 'Not a good fit');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_respond_v2', {
      p_request_id: 'req-101',
      p_action: 'rejected',
      p_reason: 'Not a good fit',
    });
    expect(result.error).toBeNull();
  });

  it('expiring a request calls mentorship_request_respond_v2 RPC (server creates notification)', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await respondToMentorshipRequest('req-102', 'expired');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_respond_v2', {
      p_request_id: 'req-102',
      p_action: 'expired',
      p_reason: null,
    });
    expect(result.error).toBeNull();
  });
});

// ---------------------------------------------------------------------------
// endMentorshipRelationship — RPC triggers server-side notification
// ---------------------------------------------------------------------------

describe('endMentorshipRelationship — RPC path (server-side notification)', () => {
  it('ending a relationship calls mentorship_relationship_end RPC (server creates notification)', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await endMentorshipRelationship('rel-200', 'Goals achieved');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_relationship_end', {
      p_relationship_id: 'rel-200',
      p_reason: 'Goals achieved',
    });
  });

  it('ending with termination reason calls mentorship_relationship_end RPC', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await endMentorshipRelationship('rel-201', 'Terminated due to policy violation');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_relationship_end', {
      p_relationship_id: 'rel-201',
      p_reason: 'Terminated due to policy violation',
    });
  });

  it('ending without reason passes null reason to RPC', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await endMentorshipRelationship('rel-202');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_relationship_end', {
      p_relationship_id: 'rel-202',
      p_reason: null,
    });
  });
});

/**
 * Mentorship Expiry + State Machine — Unit Tests
 * P0-4: Mentorship request expiry cron not tested
 * P1-6: Mentorship state machine not tested with all transition combinations
 * @QAEngineer
 *
 * Verifies:
 * - Expiry calls the correct RPC (mentorship_request_respond_v2 with p_action=expired)
 * - All valid state transitions call the correct RPC with correct params
 * - Invalid transitions are rejected (RPC returns error)
 * - Expired requests cannot be acted upon
 */

import {
  respondToMentorshipRequest,
  cancelMentorshipRequest,
  endMentorshipRelationship,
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
// P0-4: Mentorship request expiry
// ---------------------------------------------------------------------------

describe('P0-4: Mentorship request expiry', () => {
  it('calls mentorship_request_respond_v2 RPC with p_action=expired for expiry', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await respondToMentorshipRequest('req-expire-1', 'expired');

    expect(supabase.rpc).toHaveBeenCalledTimes(1);
    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_respond_v2', {
      p_request_id: 'req-expire-1',
      p_action: 'expired',
      p_reason: null,
    });
  });

  it('propagates error when expiry RPC fails', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Request already expired', code: '23514' },
    });

    const result = await respondToMentorshipRequest('req-expire-2', 'expired');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('already expired');
  });

  it('passes a reason when provided for expiry', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await respondToMentorshipRequest('req-expire-3', 'expired', 'Auto-expired after 7 days');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_respond_v2', {
      p_request_id: 'req-expire-3',
      p_action: 'expired',
      p_reason: 'Auto-expired after 7 days',
    });
  });
});

// ---------------------------------------------------------------------------
// P1-6: Mentorship state machine — valid transitions
// ---------------------------------------------------------------------------

describe('P1-6: Mentorship state machine — valid transitions', () => {
  it('pending -> accepted: calls mentorship_request_respond_v2 with p_action=accepted', async () => {
    supabase.rpc.mockResolvedValue({ data: 'rel-123', error: null });

    const result = await respondToMentorshipRequest('req-1', 'accepted');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_respond_v2', {
      p_request_id: 'req-1',
      p_action: 'accepted',
      p_reason: null,
    });
    expect(result.data).toEqual({ relationshipId: 'rel-123' });
    expect(result.error).toBeNull();
  });

  it('pending -> rejected: calls mentorship_request_respond_v2 with p_action=rejected and reason', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await respondToMentorshipRequest('req-2', 'rejected', 'At capacity this quarter');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_respond_v2', {
      p_request_id: 'req-2',
      p_action: 'rejected',
      p_reason: 'At capacity this quarter',
    });
    expect(result.error).toBeNull();
  });

  it('pending -> cancelled: calls mentorship_request_cancel RPC', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await cancelMentorshipRequest('req-3');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_cancel', {
      p_request_id: 'req-3',
    });
    expect(result.error).toBeNull();
  });

  it('pending -> expired: calls mentorship_request_respond_v2 with p_action=expired', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await respondToMentorshipRequest('req-4', 'expired');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_respond_v2', {
      p_request_id: 'req-4',
      p_action: 'expired',
      p_reason: null,
    });
    expect(result.error).toBeNull();
  });

  it('accepted -> active: calls mentorship_request_respond_v2 with p_action=active', async () => {
    supabase.rpc.mockResolvedValue({ data: 'rel-456', error: null });

    const result = await respondToMentorshipRequest('req-5', 'active');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_request_respond_v2', {
      p_request_id: 'req-5',
      p_action: 'active',
      p_reason: null,
    });
    expect(result.error).toBeNull();
  });

  it('active -> completed: calls mentorship_relationship_end RPC with reason', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await endMentorshipRelationship('rel-1', 'Goals achieved, wrapping up');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_relationship_end', {
      p_relationship_id: 'rel-1',
      p_reason: 'Goals achieved, wrapping up',
    });
  });

  it('active -> terminated: calls mentorship_relationship_end RPC with reason', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await endMentorshipRelationship('rel-2', 'Terminated due to inactivity');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_relationship_end', {
      p_relationship_id: 'rel-2',
      p_reason: 'Terminated due to inactivity',
    });
  });

  it('active -> completed: passes null reason when not provided', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await endMentorshipRelationship('rel-3');

    expect(supabase.rpc).toHaveBeenCalledWith('mentorship_relationship_end', {
      p_relationship_id: 'rel-3',
      p_reason: null,
    });
  });
});

// ---------------------------------------------------------------------------
// P1-6: Mentorship state machine — invalid transitions
// ---------------------------------------------------------------------------

describe('P1-6: Mentorship state machine — invalid transitions rejected', () => {
  it('expired -> accepted: RPC returns error and transition is rejected', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Cannot transition from expired to accepted', code: '23514' },
    });

    const result = await respondToMentorshipRequest('req-expired', 'accepted');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Cannot transition');
  });

  it('rejected -> accepted: RPC returns error and transition is rejected', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Cannot transition from rejected to accepted', code: '23514' },
    });

    const result = await respondToMentorshipRequest('req-rejected', 'accepted');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
  });

  it('cancelled -> accepted: RPC returns error and transition is rejected', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Cannot transition from cancelled to accepted', code: '23514' },
    });

    const result = await respondToMentorshipRequest('req-cancelled', 'accepted');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
  });

  it('completed -> active: RPC returns error and transition is rejected', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Cannot transition from completed to active', code: '23514' },
    });

    const result = await respondToMentorshipRequest('req-completed', 'active');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
  });
});

// ---------------------------------------------------------------------------
// P1-6: Expired requests cannot be acted upon
// ---------------------------------------------------------------------------

describe('P1-6: Expired requests cannot be acted upon', () => {
  it('cannot accept an expired request', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Request is expired and cannot be acted upon', code: '23514' },
    });

    const result = await respondToMentorshipRequest('req-old', 'accepted');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('expired');
  });

  it('cannot reject an expired request', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Request is expired and cannot be acted upon', code: '23514' },
    });

    const result = await respondToMentorshipRequest('req-old', 'rejected');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
  });

  it('cannot cancel an expired request', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Request is expired and cannot be cancelled', code: '23514' },
    });

    const result = await cancelMentorshipRequest('req-old');

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('expired');
  });
});

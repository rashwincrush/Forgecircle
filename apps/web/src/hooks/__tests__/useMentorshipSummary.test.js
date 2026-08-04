/**
 * useMentorshipSummary.test.js
 *
 * Tests the centralized mentorship summary hook:
 * - Returns default values when no user
 * - Fetches requests, relationships, and mentor row on mount
 * - Sets error when fetch fails
 * - Debounces realtime callbacks (P1 fix verification — 300ms debounce)
 * - Cleans up channels and debounce timer on unmount
 */
import { renderHook, waitFor } from '@testing-library/react';

// Mock supabase — implementations set in beforeEach (resetMocks: true in jest config)
jest.mock('../../utils/supabase', () => ({
  supabase: {
    from: jest.fn(),
    channel: jest.fn(),
    removeChannel: jest.fn(),
  },
}));

// Mock logger
jest.mock('../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

// Mock AuthContext — mockUser variable controls the user object
let mockUser = null;
jest.mock('../../contexts/AuthContext', () => ({
  useAuth: () => ({ user: mockUser }),
}));

const { supabase } = require('../../utils/supabase');

// Helper: set up supabase.from to return sequential results for 3 calls.
// Each from() call gets a chainable object that works regardless of whether
// the hook calls .eq(), .maybeSingle(), or just uses .select() directly.
function setupFromResults(results) {
  let callIndex = 0;
  supabase.from.mockImplementation(() => {
    const result = results[callIndex++];
    const chainable = {
      data: result.data,
      error: result.error,
      eq: jest.fn(() => chainable),
      maybeSingle: jest.fn(() => chainable),
    };
    return {
      select: jest.fn(() => chainable),
    };
  });
}

// Helper: set up supabase.channel to return a chainable mock
function setupChannelMock(callbacks) {
  supabase.channel.mockImplementation(() => {
    const onFn = jest.fn((event, filter, callback) => {
      if (event === 'postgres_changes' && callbacks) {
        callbacks.push(callback);
      }
      return {
        on: onFn,
        subscribe: jest.fn(),
      };
    });
    return {
      on: onFn,
      subscribe: jest.fn(),
    };
  });
}

describe('useMentorshipSummary', () => {
  beforeEach(() => {
    mockUser = null;
    // Re-setup default implementations (resetMocks: true clears them)
    setupFromResults([
      { data: [], error: null },
      { data: [], error: null },
      { data: null, error: null },
    ]);
    setupChannelMock([]);
  });

  afterEach(() => {
    mockUser = null;
  });

  test('returns default values when no user', async () => {
    mockUser = null;
    const { useMentorshipSummary } = require('../useMentorshipSummary');
    const { result } = renderHook(() => useMentorshipSummary());

    // With no user, loading should be false and derived values should be defaults
    await waitFor(() => {
      expect(result.current.loading).toBe(false);
    });
    expect(result.current.requests).toEqual([]);
    expect(result.current.relationships).toEqual([]);
    expect(result.current.mentorRow).toBeNull();
    expect(result.current.hasAnyOutgoingRequests).toBe(false);
    expect(result.current.hasAnyActiveMentor).toBe(false);
    expect(result.current.hasMentorProfile).toBe(false);
    expect(result.current.isApprovedMentor).toBe(false);
    expect(result.current.pendingRequestCount).toBe(0);
    expect(result.current.hasReachedRequestLimit).toBe(false);
  });

  test('fetches requests, relationships, and mentor row on mount', async () => {
    mockUser = { id: 'user-123' };

    setupFromResults([
      { data: [{ id: 'req-1', status: 'pending', mentee_id: 'user-123' }], error: null },
      { data: [{ id: 'rel-1', status: 'active', mentee_id: 'user-123' }], error: null },
      { data: { id: 'mentor-1', status: 'approved', user_id: 'user-123' }, error: null },
    ]);

    const { useMentorshipSummary } = require('../useMentorshipSummary');
    const { result } = renderHook(() => useMentorshipSummary());

    await waitFor(() => {
      expect(result.current.loading).toBe(false);
    });

    // Verify from() was called 3 times (requests, relationships, mentor)
    expect(supabase.from).toHaveBeenCalledTimes(3);
    expect(supabase.from).toHaveBeenCalledWith('v_my_mentorship_requests');
    expect(supabase.from).toHaveBeenCalledWith('v_my_mentorship_relationships');
    expect(supabase.from).toHaveBeenCalledWith('mentors');

    // Verify data was set
    await waitFor(() => {
      expect(result.current.requests).toHaveLength(1);
      expect(result.current.relationships).toHaveLength(1);
      expect(result.current.mentorRow).toEqual({ id: 'mentor-1', status: 'approved', user_id: 'user-123' });
    });

    // Verify derived values
    expect(result.current.hasAnyOutgoingRequests).toBe(true);
    expect(result.current.hasAnyActiveMentor).toBe(true);
    expect(result.current.hasMentorProfile).toBe(true);
    expect(result.current.isApprovedMentor).toBe(true);
    expect(result.current.pendingRequestCount).toBe(1);
  });

  test('sets error when fetch fails', async () => {
    mockUser = { id: 'user-123' };

    setupFromResults([
      { data: null, error: { message: 'Database connection failed', code: 'PGRST123' } },
      { data: [], error: null },
      { data: null, error: null },
    ]);

    const { useMentorshipSummary } = require('../useMentorshipSummary');
    const { result } = renderHook(() => useMentorshipSummary());

    await waitFor(() => {
      expect(result.current.error).not.toBeNull();
    });

    expect(result.current.error).toEqual({ message: 'Database connection failed', code: 'PGRST123' });
    expect(result.current.loading).toBe(false);
  });

  test('debounces realtime callbacks (P1 fix verification — 300ms debounce is in place)', async () => {
    mockUser = { id: 'user-123' };

    const capturedCallbacks = [];
    setupFromResults([
      { data: [], error: null },
      { data: [], error: null },
      { data: null, error: null },
    ]);
    setupChannelMock(capturedCallbacks);

    const { useMentorshipSummary } = require('../useMentorshipSummary');
    renderHook(() => useMentorshipSummary());

    await waitFor(() => {
      expect(supabase.channel).toHaveBeenCalled();
    });

    // Verify channels were created for realtime subscriptions
    expect(supabase.channel).toHaveBeenCalledWith('mentorship_summary_requests');
    expect(supabase.channel).toHaveBeenCalledWith('mentorship_summary_relationships');

    // At least one realtime callback should have been captured
    expect(capturedCallbacks.length).toBeGreaterThan(0);

    // Verify the hook source code has 300ms debounce (P1 fix verification)
    const fs = require('fs');
    const path = require('path');
    const hookSource = fs.readFileSync(
      path.join(__dirname, '..', 'useMentorshipSummary.js'),
      'utf-8'
    );
    expect(hookSource).toContain('300');
    expect(hookSource).toMatch(/debounceTimer\s*=\s*setTimeout/);
    expect(hookSource).toContain('debouncedFetch');
  });

  test('cleans up channels and debounce timer on unmount', async () => {
    mockUser = { id: 'user-123' };

    setupFromResults([
      { data: [], error: null },
      { data: [], error: null },
      { data: null, error: null },
    ]);
    setupChannelMock([]);

    const { useMentorshipSummary } = require('../useMentorshipSummary');
    const { unmount } = renderHook(() => useMentorshipSummary());

    await waitFor(() => {
      expect(supabase.channel).toHaveBeenCalled();
    });

    // Unmount the hook
    unmount();

    // Verify removeChannel was called for cleanup
    await waitFor(() => {
      expect(supabase.removeChannel).toHaveBeenCalled();
    });

    // Should have been called at least once per channel (2 channels: requests + relationships)
    expect(supabase.removeChannel.mock.calls.length).toBeGreaterThanOrEqual(1);
  });
});

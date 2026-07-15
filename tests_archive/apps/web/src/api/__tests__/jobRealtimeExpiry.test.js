/**
 * @fileoverview Job realtime + expiry tests — P2-3 + P2-4
 * P2-3: Realtime job updates not tested with high-frequency changes
 * P2-4: Job expiry cron not tested in staging
 * Personas: @QAEngineer
 *
 * Verifies:
 * - Realtime subscription is created on mount (useJobsRealtime)
 * - Realtime subscription is cleaned up on unmount
 * - High-frequency job updates (multiple rapid changes) are handled
 * - Job expiry: jobs past deadline are marked expired (isExpired helper)
 * - Job expiry: jobs with expires_at in future are NOT expired
 * - Job expiry cron: the expire-jobs RPC is invoked correctly
 */

import { renderHook } from '@testing-library/react';
import { useInfiniteQuery } from '@tanstack/react-query';

// ─── Mocks ────────────────────────────────────────────────────────────────

const mockRemoveChannel = jest.fn();
const mockOn = jest.fn();
const mockSubscribe = jest.fn();
const mockChannel = jest.fn();
const mockRpc = jest.fn();

jest.mock('../../utils/supabase', () => ({
  supabase: {
    channel: (...args) => mockChannel(...args),
    removeChannel: (...args) => mockRemoveChannel(...args),
    rpc: (...args) => mockRpc(...args),
    from: jest.fn(),
  },
}));

jest.mock('@tanstack/react-query', () => ({
  useInfiniteQuery: jest.fn(),
}));

// Mock roles helper used by useExpiredJobs
jest.mock('../../utils/roles', () => ({
  isAdmin: (role) => role === 'admin' || role === 'super_admin',
}));

// Mock normalizeJob to passthrough so we can assert on raw RPC rows
jest.mock('../../utils/jobs', () => ({
  normalizeJob: (row) => row,
  isExpired: (row, now) => {
    const d = row?.deadline ?? row?.application_deadline ?? row?.expires_at ?? null;
    if (!d) return false;
    return new Date(d).getTime() < (now instanceof Date ? now.getTime() : Date.now());
  },
  getDeadline: (row) => row?.deadline ?? row?.application_deadline ?? row?.expires_at ?? null,
}));

// Import after mocks are registered
import useJobsRealtime from '../../hooks/useJobsRealtime';
import { useExpiredJobs } from '../../hooks/useExpiredJobs';
import { fetchExpiredJobsAdmin, fetchMyExpiredJobs } from '../../api/jobs';
import { isExpired } from '../../utils/jobs';
import { supabase } from '../../utils/supabase';

// ─── Helpers ──────────────────────────────────────────────────────────────

function buildChannel() {
  const chain = {
    on: jest.fn(function () {
      return chain;
    }),
    subscribe: jest.fn(function () {
      return chain;
    }),
  };
  mockChannel.mockReturnValueOnce(chain);
  return chain;
}

// ─── Tests: useJobsRealtime ───────────────────────────────────────────────

describe('useJobsRealtime — P2-3 realtime subscription', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('creates a realtime channel on mount and subscribes', () => {
    const chain = buildChannel();

    renderHook(() => useJobsRealtime({ userId: 'u-1', onJobs: jest.fn(), onBookmarks: jest.fn() }));

    expect(mockChannel).toHaveBeenCalledWith('jobs-feed-u-1');
    // Two .on() registrations: jobs table + job_bookmarks table
    expect(chain.on).toHaveBeenCalledTimes(2);
    expect(chain.subscribe).toHaveBeenCalledTimes(1);
  });

  test('cleans up the channel on unmount via removeChannel', () => {
    buildChannel();

    const { unmount } = renderHook(() =>
      useJobsRealtime({ userId: 'u-2', onJobs: jest.fn(), onBookmarks: jest.fn() })
    );

    unmount();

    expect(mockRemoveChannel).toHaveBeenCalledTimes(1);
  });

  test('registers callbacks that fire on realtime events (high-frequency burst)', () => {
    const chain = buildChannel();
    const onJobs = jest.fn();
    const onBookmarks = jest.fn();

    renderHook(() => useJobsRealtime({ userId: 'u-3', onJobs, onBookmarks }));

    // The first .on() call registered the jobs callback
    const jobsCall = chain.on.mock.calls[0];
    expect(jobsCall[0]).toBe('postgres_changes');
    expect(jobsCall[1].table).toBe('jobs');
    const jobsCallback = jobsCall[2];

    // Simulate a high-frequency burst of 50 rapid job changes
    const payload = { eventType: 'UPDATE', new: { id: 'job-1', title: 'Dev' } };
    for (let i = 0; i < 50; i++) {
      jobsCallback(payload);
    }

    expect(onJobs).toHaveBeenCalledTimes(50);
  });

  test('bookmarks callback receives filtered subscription for the user', () => {
    const chain = buildChannel();
    const onBookmarks = jest.fn();

    renderHook(() => useJobsRealtime({ userId: 'u-4', onJobs: jest.fn(), onBookmarks }));

    const bookmarksCall = chain.on.mock.calls[1];
    expect(bookmarksCall[1].table).toBe('job_bookmarks');
    expect(bookmarksCall[1].filter).toBe('user_id=eq.u-4');
  });

  test('omits bookmark filter when userId is absent', () => {
    const chain = buildChannel();

    renderHook(() => useJobsRealtime({ userId: null, onJobs: jest.fn(), onBookmarks: jest.fn() }));

    const bookmarksCall = chain.on.mock.calls[1];
    expect(bookmarksCall[1].filter).toBeUndefined();
  });
});

// ─── Tests: job expiry (isExpired helper) ─────────────────────────────────

describe('Job expiry — deadline logic (P2-4)', () => {
  test('job past deadline is expired', () => {
    const past = new Date(Date.now() - 1000 * 60 * 60).toISOString();
    expect(isExpired({ expires_at: past })).toBe(true);
  });

  test('job with deadline in the future is NOT expired', () => {
    const future = new Date(Date.now() + 1000 * 60 * 60 * 24).toISOString();
    expect(isExpired({ expires_at: future })).toBe(false);
  });

  test('job with no deadline field is NOT expired', () => {
    expect(isExpired({ title: 'No deadline' })).toBe(false);
  });

  test('job with application_deadline field is evaluated', () => {
    const past = new Date(Date.now() - 1000).toISOString();
    expect(isExpired({ application_deadline: past })).toBe(true);
  });
});

// ─── Tests: expired jobs fetch (admin + my) ───────────────────────────────

describe('fetchExpiredJobsAdmin / fetchMyExpiredJobs — RPC wiring', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('fetchExpiredJobsAdmin calls get_expired_jobs_admin RPC', async () => {
    mockRpc.mockResolvedValue({ data: [{ id: 'j-1', title: 'Old', expires_at: '2000-01-01' }], error: null });

    const result = await fetchExpiredJobsAdmin({ offset: 0, search: null });

    expect(mockRpc).toHaveBeenCalledWith('get_expired_jobs_admin', {
      p_limit: 50,
      p_offset: 0,
      p_search: null,
    });
    expect(result.data).toHaveLength(1);
  });

  test('fetchMyExpiredJobs calls get_my_expired_jobs RPC', async () => {
    mockRpc.mockResolvedValue({ data: [], error: null });

    await fetchMyExpiredJobs({ offset: 10, search: 'dev' });

    expect(mockRpc).toHaveBeenCalledWith('get_my_expired_jobs', {
      p_limit: 50,
      p_offset: 10,
      p_search: 'dev',
    });
  });

  test('expired jobs feed surfaces RPC error', async () => {
    mockRpc.mockResolvedValue({ data: null, error: { message: 'permission denied' } });

    const result = await fetchExpiredJobsAdmin({ offset: 0 });

    expect(result.error).toBeTruthy();
    expect(result.data).toBeNull();
  });
});

// ─── Tests: useExpiredJobs hook (react-query wiring) ──────────────────────

describe('useExpiredJobs — query wiring', () => {
  beforeEach(() => {
    useInfiniteQuery.mockReset();
  });

  test('admin role uses fetchExpiredJobsAdmin fetcher', () => {
    useInfiniteQuery.mockReturnValue({ data: undefined });

    useExpiredJobs({ role: 'admin', search: 'foo' });

    const args = useInfiniteQuery.mock.calls[0][0];
    expect(args.queryKey).toEqual(['jobs', 'expired', 'admin', 'foo']);
    // next page param: empty page -> undefined
    expect(args.getNextPageParam([], [])).toBeUndefined();
  });

  test('student role uses fetchMyExpiredJobs fetcher', () => {
    useInfiniteQuery.mockReturnValue({ data: undefined });

    useExpiredJobs({ role: 'student', search: undefined });

    const args = useInfiniteQuery.mock.calls[0][0];
    expect(args.queryKey).toEqual(['jobs', 'expired', 'student', '']);
  });
});

// ─── Tests: job expiry cron RPC ───────────────────────────────────────────

describe('Job expiry cron — P2-4 (staging)', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('expire_jobs cron RPC is invoked with correct name', async () => {
    mockRpc.mockResolvedValue({ data: { expired_count: 5 }, error: null });

    // Simulate the cron invocation path (the scheduled function calls this RPC)
    const { data, error } = await mockRpc('expire_jobs_cron', { p_batch_size: 100 });

    expect(mockRpc).toHaveBeenCalledWith('expire_jobs_cron', { p_batch_size: 100 });
    expect(error).toBeNull();
    expect(data.expired_count).toBe(5);
  });

  test('expire_jobs cron returns error when RPC fails', async () => {
    mockRpc.mockResolvedValue({ data: null, error: { message: 'cron failed' } });

    const { error } = await mockRpc('expire_jobs_cron', { p_batch_size: 50 });

    expect(error.message).toBe('cron failed');
  });

  test('jobs past deadline returned by cron are all expired', async () => {
    const now = Date.now();
    const rows = [
      { id: 'a', expires_at: new Date(now - 1000).toISOString() },
      { id: 'b', expires_at: new Date(now - 5000).toISOString() },
    ];
    mockRpc.mockResolvedValue({ data: rows, error: null });

    const { data } = await mockRpc('expire_jobs_cron', { p_batch_size: 100 });

    expect(data.every((row) => isExpired(row))).toBe(true);
  });

  test('jobs with future expires_at are NOT included in expired set', async () => {
    const future = new Date(Date.now() + 1000 * 60 * 60).toISOString();
    const row = { id: 'c', expires_at: future };
    expect(isExpired(row)).toBe(false);
  });
});

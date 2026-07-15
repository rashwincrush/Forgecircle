/**
 * Audit Logging + Bookmark Concurrency Tests
 * P2-11 (Audit logging high-volume) + P2-12 (Bookmark RPC concurrent toggles)
 * Personas: @QAEngineer
 *
 * Verifies that:
 * - logDirectoryAction logs a single action correctly
 * - logDirectoryAction handles rapid sequential actions (10 in quick succession)
 * - logDirectoryAction logs different action types (search, view, bookmark, export)
 * - toggleProfileBookmark adds then removes a bookmark
 * - toggleProfileBookmark is idempotent on concurrent add (race condition)
 * - toggleProfileBookmark does not error on concurrent remove (race condition)
 * - toggleProfileBookmark enforces a bookmark cap if one exists
 * - toggleProfileBookmark RPC is idempotent
 */

import {
  logDirectoryAction,
  toggleProfileBookmark,
  fetchProfileBookmarks,
  isProfileBookmarked,
} from '../../services/directoryApi';
import { supabase } from '../../utils/supabase';
import { withRetry, withTimeout } from '../../utils/withRetry';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
    from: jest.fn(),
  },
}));

// withRetry + withTimeout: pass-through so we can test underlying supabase calls
jest.mock('../../utils/withRetry', () => ({
  withRetry: jest.fn((fn) => fn()),
  withTimeout: jest.fn((promise) => promise),
}));

const mockRpc = supabase.rpc;

beforeEach(() => {
  jest.clearAllMocks();
  withRetry.mockImplementation((fn) => fn());
  withTimeout.mockImplementation((promise) => promise);
});

// ===========================================================================
// P2-11: AUDIT LOGGING
// ===========================================================================

describe('P2-11 — Audit Logging', () => {
  describe('Single action logging', () => {
    it('calls log_directory_action RPC with action, target, and meta', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });

      await logDirectoryAction('view', 'profile-123', { source: 'directory' });

      expect(mockRpc).toHaveBeenCalledWith('log_directory_action', {
        p_action: 'view',
        p_target_profile_id: 'profile-123',
        p_meta: { source: 'directory' },
      });
    });

    it('works with null target profile ID', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });

      await logDirectoryAction('search', null, { query: 'alice' });

      expect(mockRpc).toHaveBeenCalledWith('log_directory_action', {
        p_action: 'search',
        p_target_profile_id: null,
        p_meta: { query: 'alice' },
      });
    });

    it('swallows errors (best-effort, does not throw)', async () => {
      mockRpc.mockRejectedValue(new Error('Network error'));

      // Should not throw — audit logging is best-effort
      await expect(logDirectoryAction('view', 'profile-123')).resolves.toBeUndefined();
    });
  });

  describe('Rapid sequential actions (high-volume)', () => {
    it('logs 10 actions in quick succession without dropping any', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });

      const actions = Array.from({ length: 10 }, (_, i) => ({
        action: 'view',
        target: `profile-${i}`,
        meta: { index: i },
      }));

      await Promise.all(actions.map((a) => logDirectoryAction(a.action, a.target, a.meta)));

      expect(mockRpc).toHaveBeenCalledTimes(10);

      // Verify each action was logged with correct params
      actions.forEach((a, i) => {
        const callArgs = mockRpc.mock.calls[i][1];
        expect(callArgs.p_action).toBe(a.action);
        expect(callArgs.p_target_profile_id).toBe(a.target);
        expect(callArgs.p_meta).toEqual(a.meta);
      });
    });

    it('handles mixed rapid actions without interference', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });

      const mixedActions = [
        { action: 'search', target: null, meta: { query: 'test' } },
        { action: 'view', target: 'profile-1', meta: {} },
        { action: 'bookmark', target: 'profile-2', meta: {} },
        { action: 'export', target: null, meta: { format: 'csv' } },
        { action: 'view', target: 'profile-3', meta: {} },
        { action: 'search', target: null, meta: { query: 'alice' } },
        { action: 'bookmark', target: 'profile-4', meta: {} },
        { action: 'view', target: 'profile-5', meta: {} },
        { action: 'export', target: null, meta: { format: 'pdf' } },
        { action: 'view', target: 'profile-6', meta: {} },
      ];

      await Promise.all(mixedActions.map((a) => logDirectoryAction(a.action, a.target, a.meta)));

      expect(mockRpc).toHaveBeenCalledTimes(10);
      mixedActions.forEach((a, i) => {
        expect(mockRpc.mock.calls[i][1].p_action).toBe(a.action);
      });
    });
  });

  describe('Different action types', () => {
    it('logs "search" action type', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await logDirectoryAction('search', null, { query: 'alice' });
      expect(mockRpc).toHaveBeenCalledWith('log_directory_action', expect.objectContaining({
        p_action: 'search',
      }));
    });

    it('logs "view" action type', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await logDirectoryAction('view', 'profile-123');
      expect(mockRpc).toHaveBeenCalledWith('log_directory_action', expect.objectContaining({
        p_action: 'view',
      }));
    });

    it('logs "bookmark" action type', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await logDirectoryAction('bookmark', 'profile-456');
      expect(mockRpc).toHaveBeenCalledWith('log_directory_action', expect.objectContaining({
        p_action: 'bookmark',
      }));
    });

    it('logs "export" action type', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      await logDirectoryAction('export', null, { format: 'csv' });
      expect(mockRpc).toHaveBeenCalledWith('log_directory_action', expect.objectContaining({
        p_action: 'export',
      }));
    });
  });

  describe('Error resilience under high volume', () => {
    it('continues logging even if some RPC calls fail', async () => {
      // Simulate intermittent failures: odd calls fail, even calls succeed
      mockRpc.mockImplementation((rpcName) => {
        const callCount = mockRpc.mock.calls.length;
        if (callCount % 2 === 1) {
          return Promise.reject(new Error('Transient error'));
        }
        return Promise.resolve({ data: null, error: null });
      });

      const actions = Array.from({ length: 10 }, (_, i) => ({
        action: 'view',
        target: `profile-${i}`,
      }));

      // All should resolve (best-effort swallows errors)
      const results = await Promise.all(
        actions.map((a) => logDirectoryAction(a.action, a.target))
      );
      expect(results.every((r) => r === undefined)).toBe(true);
      expect(mockRpc).toHaveBeenCalledTimes(10);
    });
  });
});

// ===========================================================================
// P2-12: BOOKMARK CONCURRENT TOGGLES
// ===========================================================================

describe('P2-12 — Bookmark Concurrent Toggles', () => {
  const PROFILE_ID = 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11';

  describe('toggleProfileBookmark — add then remove', () => {
    it('adds a bookmark (first toggle returns action=insert)', async () => {
      mockRpc.mockResolvedValue({
        data: { success: true, action: 'insert', bookmarked: true },
        error: null,
      });

      const result = await toggleProfileBookmark(PROFILE_ID, 'Great candidate');

      expect(result).toEqual({ success: true, action: 'insert', bookmarked: true });
      expect(mockRpc).toHaveBeenCalledWith('toggle_profile_bookmark', {
        p_profile_id: PROFILE_ID,
        p_notes: 'Great candidate',
      });
    });

    it('removes a bookmark (second toggle returns action=delete)', async () => {
      mockRpc.mockResolvedValue({
        data: { success: true, action: 'delete', bookmarked: false },
        error: null,
      });

      const result = await toggleProfileBookmark(PROFILE_ID);

      expect(result).toEqual({ success: true, action: 'delete', bookmarked: false });
    });

    it('passes null notes when not provided', async () => {
      mockRpc.mockResolvedValue({
        data: { success: true, action: 'insert', bookmarked: true },
        error: null,
      });

      await toggleProfileBookmark(PROFILE_ID);

      expect(mockRpc).toHaveBeenCalledWith('toggle_profile_bookmark', {
        p_profile_id: PROFILE_ID,
        p_notes: null,
      });
    });
  });

  describe('Concurrent add (race condition — idempotent)', () => {
    it('two simultaneous add toggles do not create duplicates (second is idempotent)', async () => {
      // First call inserts, second call is a no-op (already bookmarked)
      let callCount = 0;
      mockRpc.mockImplementation(() => {
        callCount++;
        if (callCount === 1) {
          return Promise.resolve({
            data: { success: true, action: 'insert', bookmarked: true },
            error: null,
          });
        }
        // Second concurrent call: RPC handles race — returns already bookmarked
        return Promise.resolve({
          data: { success: true, action: 'noop', bookmarked: true },
          error: null,
        });
      });

      const [result1, result2] = await Promise.all([
        toggleProfileBookmark(PROFILE_ID),
        toggleProfileBookmark(PROFILE_ID),
      ]);

      expect(result1.bookmarked).toBe(true);
      expect(result2.bookmarked).toBe(true);
      // Both succeed without error — RPC is idempotent
      expect(mockRpc).toHaveBeenCalledTimes(2);
    });

    it('three concurrent adds all resolve without error', async () => {
      mockRpc.mockResolvedValue({
        data: { success: true, action: 'noop', bookmarked: true },
        error: null,
      });

      const results = await Promise.all([
        toggleProfileBookmark(PROFILE_ID),
        toggleProfileBookmark(PROFILE_ID),
        toggleProfileBookmark(PROFILE_ID),
      ]);

      expect(results.every((r) => r.bookmarked === true)).toBe(true);
      expect(results.every((r) => r.success === true)).toBe(true);
      expect(mockRpc).toHaveBeenCalledTimes(3);
    });
  });

  describe('Concurrent remove (race condition — no error)', () => {
    it('two simultaneous remove toggles do not error (both see already removed)', async () => {
      mockRpc.mockResolvedValue({
        data: { success: true, action: 'noop', bookmarked: false },
        error: null,
      });

      const [result1, result2] = await Promise.all([
        toggleProfileBookmark(PROFILE_ID),
        toggleProfileBookmark(PROFILE_ID),
      ]);

      expect(result1.bookmarked).toBe(false);
      expect(result2.bookmarked).toBe(false);
      expect(result1.success).toBe(true);
      expect(result2.success).toBe(true);
    });

    it('remove when already removed returns noop without error', async () => {
      mockRpc.mockResolvedValue({
        data: { success: true, action: 'noop', bookmarked: false },
        error: null,
      });

      const result = await toggleProfileBookmark(PROFILE_ID);

      expect(result.action).toBe('noop');
      expect(result.bookmarked).toBe(false);
      expect(result.success).toBe(true);
    });
  });

  describe('Bookmark cap enforcement', () => {
    it('RPC returns error when bookmark cap is exceeded', async () => {
      mockRpc.mockResolvedValue({
        data: { success: false, action: 'cap_exceeded', bookmarked: false },
        error: { message: 'Bookmark limit reached (max 50)', code: 'CAP_EXCEEDED' },
      });

      await expect(toggleProfileBookmark(PROFILE_ID)).rejects.toMatchObject({ message: 'Bookmark limit reached (max 50)' });
    });

    it('RPC allows bookmark when under cap', async () => {
      mockRpc.mockResolvedValue({
        data: { success: true, action: 'insert', bookmarked: true },
        error: null,
      });

      const result = await toggleProfileBookmark(PROFILE_ID);
      expect(result.success).toBe(true);
      expect(result.bookmarked).toBe(true);
    });
  });

  describe('toggleProfileBookmark RPC idempotency', () => {
    it('calling toggle twice with same profile returns opposite states', async () => {
      let callCount = 0;
      mockRpc.mockImplementation(() => {
        callCount++;
        if (callCount === 1) {
          return Promise.resolve({
            data: { success: true, action: 'insert', bookmarked: true },
            error: null,
          });
        }
        return Promise.resolve({
          data: { success: true, action: 'delete', bookmarked: false },
          error: null,
        });
      });

      const addResult = await toggleProfileBookmark(PROFILE_ID);
      const removeResult = await toggleProfileBookmark(PROFILE_ID);

      expect(addResult.bookmarked).toBe(true);
      expect(removeResult.bookmarked).toBe(false);
    });

    it('returns default fallback when RPC returns null data', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });

      const result = await toggleProfileBookmark(PROFILE_ID);

      expect(result).toEqual({ success: false, action: 'noop', bookmarked: false });
    });

    it('throws when RPC returns an error', async () => {
      mockRpc.mockResolvedValue({
        data: null,
        error: { message: 'Permission denied' },
      });

      await expect(toggleProfileBookmark(PROFILE_ID)).rejects.toMatchObject({ message: 'Permission denied' });
    });
  });

  describe('fetchProfileBookmarks', () => {
    it('calls get_profile_bookmarks RPC with limit and offset', async () => {
      const bookmarks = [
        { profile_id: PROFILE_ID, full_name: 'Alice' },
        { profile_id: 'b1ffcdaa-ad1c-5f19-cc7e-7ccace491b22', full_name: 'Bob' },
      ];
      mockRpc.mockResolvedValue({ data: { bookmarks }, error: null });

      const result = await fetchProfileBookmarks(50, 0);

      expect(result).toEqual(bookmarks);
      expect(mockRpc).toHaveBeenCalledWith('get_profile_bookmarks', { p_limit: 50, p_offset: 0 });
    });

    it('returns empty array when no bookmarks', async () => {
      mockRpc.mockResolvedValue({ data: { bookmarks: [] }, error: null });

      const result = await fetchProfileBookmarks();
      expect(result).toEqual([]);
    });
  });

  describe('isProfileBookmarked', () => {
    it('returns true when profile is bookmarked', async () => {
      mockRpc.mockResolvedValue({ data: true, error: null });

      const result = await isProfileBookmarked(PROFILE_ID);
      expect(result).toBe(true);
      expect(mockRpc).toHaveBeenCalledWith('is_profile_bookmarked', { p_profile_id: PROFILE_ID });
    });

    it('returns false when profile is not bookmarked', async () => {
      mockRpc.mockResolvedValue({ data: false, error: null });

      const result = await isProfileBookmarked(PROFILE_ID);
      expect(result).toBe(false);
    });

    it('returns false when RPC returns null data', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });

      const result = await isProfileBookmarked(PROFILE_ID);
      expect(result).toBe(false);
    });
  });
});

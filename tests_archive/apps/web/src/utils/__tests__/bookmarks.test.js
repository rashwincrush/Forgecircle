/**
 * @fileoverview Unit tests for bookmarks utility
 * Covers: toggleBookmarkRPC, fetchJobBookmarks
 * Personas: @QAEngineer + @BackendEngineer
 */

import { toggleBookmarkRPC, fetchJobBookmarks } from '../bookmarks';

describe('bookmarks utility', () => {
  describe('toggleBookmarkRPC', () => {
    test('returns true when RPC returns true (bookmarked)', async () => {
      const supabase = {
        rpc: jest.fn().mockResolvedValue({ data: true, error: null }),
      };

      const result = await toggleBookmarkRPC(supabase, 'job-123');

      expect(supabase.rpc).toHaveBeenCalledWith('toggle_job_bookmark', { p_job_id: 'job-123' });
      expect(result).toBe(true);
    });

    test('returns false when RPC returns false (unbookmarked)', async () => {
      const supabase = {
        rpc: jest.fn().mockResolvedValue({ data: false, error: null }),
      };

      const result = await toggleBookmarkRPC(supabase, 'job-456');

      expect(result).toBe(false);
    });

    test('throws when RPC returns an error', async () => {
      const supabase = {
        rpc: jest.fn().mockResolvedValue({ data: null, error: { message: 'Not authenticated' } }),
      };

      await expect(toggleBookmarkRPC(supabase, 'job-789')).rejects.toMatchObject({ message: 'Not authenticated' });
    });

    test('throws when RPC returns a bookmark cap error', async () => {
      const supabase = {
        rpc: jest.fn().mockResolvedValue({
          data: null,
          error: { message: 'Bookmark limit reached. You can only bookmark up to 3 jobs.' },
        }),
      };

      await expect(toggleBookmarkRPC(supabase, 'job-cap')).rejects.toMatchObject({ message: /Bookmark limit reached/ });
    });

    test('throws on network error', async () => {
      const supabase = {
        rpc: jest.fn().mockRejectedValue(new Error('Network error')),
      };

      await expect(toggleBookmarkRPC(supabase, 'job-net')).rejects.toThrow('Network error');
    });

    test('returns false when RPC returns null data (edge case)', async () => {
      const supabase = {
        rpc: jest.fn().mockResolvedValue({ data: null, error: null }),
      };

      const result = await toggleBookmarkRPC(supabase, 'job-null');

      expect(result).toBe(false);
    });

    test('passes job_id as p_job_id parameter', async () => {
      const supabase = {
        rpc: jest.fn().mockResolvedValue({ data: true, error: null }),
      };

      await toggleBookmarkRPC(supabase, 'uuid-abc-123');

      expect(supabase.rpc).toHaveBeenCalledWith('toggle_job_bookmark', { p_job_id: 'uuid-abc-123' });
    });
  });

  describe('fetchJobBookmarks', () => {
    test('returns bookmarked job IDs on success', async () => {
      const supabase = {
        from: jest.fn().mockReturnValue({
          select: jest.fn().mockReturnValue({
            eq: jest.fn().mockResolvedValue({
              data: [{ job_id: 'job-1' }, { job_id: 'job-2' }],
              error: null,
            }),
          }),
        }),
      };

      const { data, error } = await fetchJobBookmarks(supabase, 'user-123');

      expect(supabase.from).toHaveBeenCalledWith('job_bookmarks');
      expect(data).toEqual([{ job_id: 'job-1' }, { job_id: 'job-2' }]);
      expect(error).toBeNull();
    });

    test('returns empty data when user has no bookmarks', async () => {
      const supabase = {
        from: jest.fn().mockReturnValue({
          select: jest.fn().mockReturnValue({
            eq: jest.fn().mockResolvedValue({ data: [], error: null }),
          }),
        }),
      };

      const { data, error } = await fetchJobBookmarks(supabase, 'user-empty');

      expect(data).toEqual([]);
      expect(error).toBeNull();
    });

    test('returns error when query fails', async () => {
      const supabase = {
        from: jest.fn().mockReturnValue({
          select: jest.fn().mockReturnValue({
            eq: jest.fn().mockResolvedValue({ data: null, error: { message: 'RLS denied' } }),
          }),
        }),
      };

      const { data, error } = await fetchJobBookmarks(supabase, 'user-denied');

      expect(data).toBeNull();
      expect(error).toEqual({ message: 'RLS denied' });
    });
  });
});

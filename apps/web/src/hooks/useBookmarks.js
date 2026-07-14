// frontend/src/hooks/useBookmarks.js
import { useState, useEffect, useCallback } from 'react';
import { fetchProfileBookmarks } from '../services/directoryApi';

/**
 * useBookmarks — loads the current user's bookmarked profiles.
 *
 * @param {boolean} enabled - Whether to fetch (gated on auth)
 * @returns {{ bookmarks: Array, loading: boolean, error: string|null, reload: Function }}
 */
export default function useBookmarks(enabled = true) {
  const [bookmarks, setBookmarks] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const load = useCallback(async () => {
    if (!enabled) {
      setBookmarks([]);
      setLoading(false);
      return;
    }
    setLoading(true);
    setError(null);
    try {
      const data = await fetchProfileBookmarks(50, 0);
      setBookmarks(Array.isArray(data) ? data : []);
    } catch (err) {
      setError(err?.message || 'Failed to load bookmarks');
      setBookmarks([]);
    } finally {
      setLoading(false);
    }
  }, [enabled]);

  useEffect(() => {
    load();
  }, [load]);

  return { bookmarks, loading, error, reload: load };
}

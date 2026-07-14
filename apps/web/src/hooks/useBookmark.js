// frontend/src/hooks/useBookmark.js
import { useState, useCallback, useEffect } from 'react';
import { toggleProfileBookmark, isProfileBookmarked } from '../services/directoryApi';

/**
 * useBookmark — manages the bookmark state for a single profile.
 *
 * @param {string|null} profileId - The profile to track bookmark state for
 * @param {string|null} currentUserId - The current user's ID (to prevent self-bookmarking)
 * @returns {{ bookmarked: boolean, loading: boolean, toggling: boolean, toggle: Function }}
 */
export default function useBookmark(profileId, currentUserId) {
  const [bookmarked, setBookmarked] = useState(false);
  const [loading, setLoading] = useState(true);
  const [toggling, setToggling] = useState(false);

  // Fetch initial bookmark state
  useEffect(() => {
    if (!profileId || (currentUserId && profileId === currentUserId)) {
      setBookmarked(false);
      setLoading(false);
      return;
    }
    let ignore = false;
    (async () => {
      setLoading(true);
      try {
        const result = await isProfileBookmarked(profileId);
        if (!ignore) setBookmarked(result);
      } catch (_) {
        if (!ignore) setBookmarked(false);
      } finally {
        if (!ignore) setLoading(false);
      }
    })();
    return () => { ignore = true; };
  }, [profileId, currentUserId]);

  const toggle = useCallback(async () => {
    if (!profileId || (currentUserId && profileId === currentUserId)) return;
    setToggling(true);
    try {
      const result = await toggleProfileBookmark(profileId);
      if (result?.success) {
        setBookmarked(result.bookmarked);
      }
      return result;
    } finally {
      setToggling(false);
    }
  }, [profileId, currentUserId]);

  return { bookmarked, loading, toggling, toggle };
}

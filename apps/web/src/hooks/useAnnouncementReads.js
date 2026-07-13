import { useState, useEffect, useCallback } from 'react';

const STORAGE_KEY = 'forgecircle_announcement_reads';

function getStorageKey(userId) {
  return userId ? `${STORAGE_KEY}_${userId}` : STORAGE_KEY;
}

function readState(userId) {
  try {
    const raw = localStorage.getItem(getStorageKey(userId));
    if (!raw) return { readIds: new Set(), lastVisit: null };
    const parsed = JSON.parse(raw);
    return {
      readIds: new Set(Array.isArray(parsed.readIds) ? parsed.readIds : []),
      lastVisit: parsed.lastVisit || null,
    };
  } catch {
    return { readIds: new Set(), lastVisit: null };
  }
}

function writeState(userId, readIds, lastVisit) {
  try {
    localStorage.setItem(
      getStorageKey(userId),
      JSON.stringify({ readIds: Array.from(readIds), lastVisit })
    );
  } catch {
    // ignore
  }
}

export function useAnnouncementReads(userId) {
  const [readIds, setReadIds] = useState(() => readState(userId).readIds);
  const [lastVisit, setLastVisit] = useState(() => readState(userId).lastVisit);

  // Rehydrate when userId changes
  useEffect(() => {
    const state = readState(userId);
    setReadIds(state.readIds);
    setLastVisit(state.lastVisit);
  }, [userId]);

  const isRead = useCallback(
    (announcementId) => readIds.has(announcementId),
    [readIds]
  );

  const isNew = useCallback(
    (announcement) => {
      if (!lastVisit) return false;
      const created = new Date(announcement.created_at).getTime();
      return created > new Date(lastVisit).getTime() && !readIds.has(announcement.id);
    },
    [lastVisit, readIds]
  );

  const markAsRead = useCallback(
    (announcementId) => {
      setReadIds((prev) => {
        if (prev.has(announcementId)) return prev;
        const next = new Set(prev);
        next.add(announcementId);
        writeState(userId, next, lastVisit);
        return next;
      });
    },
    [userId, lastVisit]
  );

  const markAllAsRead = useCallback(
    (announcementIds) => {
      setReadIds((prev) => {
        const next = new Set(prev);
        announcementIds.forEach((id) => next.add(id));
        writeState(userId, next, lastVisit);
        return next;
      });
    },
    [userId, lastVisit]
  );

  const updateLastVisit = useCallback(() => {
    const now = new Date().toISOString();
    setLastVisit(now);
    writeState(userId, readIds, now);
  }, [userId, readIds]);

  return { isRead, isNew, markAsRead, markAllAsRead, lastVisit, updateLastVisit };
}

/**
 * useAnnouncementReads — Unit Tests
 * FADOS V4 — @QAEngineer + @SecurityAudit
 * Date: 2026-06-16
 */

import { renderHook, act } from '@testing-library/react';
import { useAnnouncementReads } from '../useAnnouncementReads';

const USER_ID = 'test-user-123';
const OTHER_USER = 'other-user-456';

beforeEach(() => {
  localStorage.clear();
});

afterEach(() => {
  localStorage.clear();
});

describe('useAnnouncementReads', () => {
  it('initializes empty for new user', () => {
    const { result } = renderHook(() => useAnnouncementReads(USER_ID));
    expect(result.current.isRead('announcement-1')).toBe(false);
    expect(result.current.lastVisit).toBeNull();
  });

  it('marks a single announcement as read', () => {
    const { result } = renderHook(() => useAnnouncementReads(USER_ID));
    act(() => {
      result.current.markAsRead('announcement-1');
    });
    expect(result.current.isRead('announcement-1')).toBe(true);
    expect(result.current.isRead('announcement-2')).toBe(false);
  });

  it('marks multiple announcements as read', () => {
    const { result } = renderHook(() => useAnnouncementReads(USER_ID));
    act(() => {
      result.current.markAllAsRead(['a1', 'a2', 'a3']);
    });
    expect(result.current.isRead('a1')).toBe(true);
    expect(result.current.isRead('a2')).toBe(true);
    expect(result.current.isRead('a3')).toBe(true);
  });

  it('tracks last visit time', () => {
    const { result } = renderHook(() => useAnnouncementReads(USER_ID));
    act(() => {
      result.current.updateLastVisit();
    });
    expect(result.current.lastVisit).not.toBeNull();
    const visitDate = new Date(result.current.lastVisit);
    expect(visitDate.getTime()).toBeLessThanOrEqual(Date.now());
  });

  it('identifies new announcements based on last visit', () => {
    const { result } = renderHook(() => useAnnouncementReads(USER_ID));

    // Set last visit to 1 hour ago
    const oneHourAgo = new Date(Date.now() - 60 * 60 * 1000).toISOString();
    act(() => {
      result.current.updateLastVisit();
    });
    // Override with older date by manipulating localStorage directly
    localStorage.setItem(
      `forgecircle_announcement_reads_${USER_ID}`,
      JSON.stringify({ readIds: [], lastVisit: oneHourAgo })
    );

    // Re-render to pick up localStorage change
    const { result: result2 } = renderHook(() => useAnnouncementReads(USER_ID));

    // Announcement created 30 minutes ago should be new
    const recentAnnouncement = { id: 'new-1', created_at: new Date(Date.now() - 30 * 60 * 1000).toISOString() };
    expect(result2.current.isNew(recentAnnouncement)).toBe(true);

    // Already read announcement should not be new
    const readAnnouncement = { id: 'read-1', created_at: new Date(Date.now() - 30 * 60 * 1000).toISOString() };
    act(() => {
      result2.current.markAsRead('read-1');
    });
    expect(result2.current.isNew(readAnnouncement)).toBe(false);
  });

  it('does not mark as new when no last visit exists', () => {
    const { result } = renderHook(() => useAnnouncementReads(USER_ID));
    const announcement = { id: 'a1', created_at: new Date().toISOString() };
    expect(result.current.isNew(announcement)).toBe(false);
  });

  it('isolates storage per user', () => {
    const { result: resultA } = renderHook(() => useAnnouncementReads(USER_ID));
    act(() => {
      resultA.current.markAsRead('announcement-1');
    });

    const { result: resultB } = renderHook(() => useAnnouncementReads(OTHER_USER));
    expect(resultB.current.isRead('announcement-1')).toBe(false);
  });

  it('rehydrates from localStorage on mount', () => {
    // Pre-seed localStorage
    localStorage.setItem(
      `forgecircle_announcement_reads_${USER_ID}`,
      JSON.stringify({ readIds: ['seed-1', 'seed-2'], lastVisit: '2026-06-01T00:00:00Z' })
    );

    const { result } = renderHook(() => useAnnouncementReads(USER_ID));
    expect(result.current.isRead('seed-1')).toBe(true);
    expect(result.current.isRead('seed-2')).toBe(true);
    expect(result.current.lastVisit).toBe('2026-06-01T00:00:00Z');
  });

  it('handles corrupted localStorage gracefully', () => {
    localStorage.setItem(`forgecircle_announcement_reads_${USER_ID}`, 'not-json');
    const { result } = renderHook(() => useAnnouncementReads(USER_ID));
    expect(result.current.isRead('anything')).toBe(false);
    expect(result.current.lastVisit).toBeNull();
  });

  it('idempotent markAsRead does not duplicate', () => {
    const { result } = renderHook(() => useAnnouncementReads(USER_ID));
    act(() => {
      result.current.markAsRead('a1');
      result.current.markAsRead('a1');
      result.current.markAsRead('a1');
    });
    const stored = JSON.parse(localStorage.getItem(`forgecircle_announcement_reads_${USER_ID}`));
    expect(stored.readIds.filter((id) => id === 'a1').length).toBe(1);
  });
});

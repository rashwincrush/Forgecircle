// Tests for useBookmark hook
import { renderHook, act } from '@testing-library/react';
import useBookmark from '../useBookmark';

// Mock directoryApi
jest.mock('../../services/directoryApi', () => ({
  toggleProfileBookmark: jest.fn(),
  isProfileBookmarked: jest.fn(),
}));

const { toggleProfileBookmark, isProfileBookmarked } = require('../../services/directoryApi');

describe('useBookmark', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    isProfileBookmarked.mockResolvedValue(false);
    toggleProfileBookmark.mockResolvedValue({ success: true, action: 'added', bookmarked: true });
  });

  test('returns default state when no profileId', async () => {
    const { result } = renderHook(() => useBookmark(null, 'user-1'));
    expect(result.current.bookmarked).toBe(false);
    expect(result.current.loading).toBe(false);
  });

  test('prevents self-bookmarking', async () => {
    const { result } = renderHook(() => useBookmark('same-id', 'same-id'));
    expect(result.current.bookmarked).toBe(false);
    expect(result.current.loading).toBe(false);
    expect(isProfileBookmarked).not.toHaveBeenCalled();
  });

  test('fetches initial bookmark state', async () => {
    isProfileBookmarked.mockResolvedValue(true);
    const { result } = renderHook(() => useBookmark('profile-1', 'user-1'));
    // Wait for effect
    await act(async () => {
      await new Promise(r => setTimeout(r, 100));
    });
    expect(isProfileBookmarked).toHaveBeenCalledWith('profile-1');
    expect(result.current.bookmarked).toBe(true);
  });

  test('toggle calls toggleProfileBookmark and updates state', async () => {
    const { result } = renderHook(() => useBookmark('profile-1', 'user-1'));
    await act(async () => {
      await new Promise(r => setTimeout(r, 100));
    });
    expect(result.current.bookmarked).toBe(false);

    await act(async () => {
      const res = await result.current.toggle();
      expect(res.success).toBe(true);
    });
    expect(toggleProfileBookmark).toHaveBeenCalledWith('profile-1');
    expect(result.current.bookmarked).toBe(true);
  });

  test('toggle is a no-op when no profileId', async () => {
    const { result } = renderHook(() => useBookmark(null, 'user-1'));
    await act(async () => {
      const res = await result.current.toggle();
      expect(res).toBeUndefined();
    });
    expect(toggleProfileBookmark).not.toHaveBeenCalled();
  });
});

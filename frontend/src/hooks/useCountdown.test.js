import { renderHook, waitFor } from '@testing-library/react';
import { useCountdown } from './useCountdown';

describe('useCountdown', () => {
  const now = Date.now();

  test('returns null when no target date is provided', () => {
    const { result } = renderHook(() => useCountdown(null));
    expect(result.current).toBeNull();
  });

  test('returns expired state when target date is in the past', () => {
    const pastDate = new Date(now - 1000).toISOString();
    const { result } = renderHook(() => useCountdown(pastDate));
    expect(result.current.isExpired).toBe(true);
    expect(result.current.days).toBe(0);
    expect(result.current.hours).toBe(0);
    expect(result.current.minutes).toBe(0);
    expect(result.current.seconds).toBe(0);
  });

  test('calculates time remaining correctly for future date', () => {
    // Use a fixed future date far enough out that millisecond drift doesn't matter
    const futureDate = new Date(Date.now() + 90000).toISOString(); // 90 seconds
    const { result } = renderHook(() => useCountdown(futureDate));
    expect(result.current.isExpired).toBe(false);
    expect(result.current.days).toBe(0);
    expect(result.current.hours).toBe(0);
    expect(result.current.minutes).toBe(1);
    expect(result.current.seconds).toBeGreaterThanOrEqual(28);
    expect(result.current.seconds).toBeLessThanOrEqual(30);
  });

  test('counts down over time', async () => {
    // 2 seconds in the future
    const futureDate = new Date(Date.now() + 2000).toISOString();
    const { result } = renderHook(() => useCountdown(futureDate));

    expect(result.current.isExpired).toBe(false);

    await waitFor(() => expect(result.current.isExpired).toBe(true), { timeout: 4000 });
  });
});

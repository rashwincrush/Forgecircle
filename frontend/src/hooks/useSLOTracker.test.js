import { renderHook, act } from '@testing-library/react';
import { useSLOTracker } from './useSLOTracker';

describe('useSLOTracker', () => {
  beforeEach(() => {
    jest.spyOn(console, 'warn').mockImplementation(() => {});
  });

  afterEach(() => {
    jest.restoreAllMocks();
  });

  test('tracks latency within budget', () => {
    const { result } = renderHook(() => useSLOTracker('testOp', 1000));

    act(() => result.current.start());
    const report = act(() => result.current.end(true));

    expect(report.withinBudget).toBe(true);
    expect(report.success).toBe(true);
    expect(report.elapsed).toBeGreaterThanOrEqual(0);
  });

  test('warns when budget is exceeded', () => {
    jest.useFakeTimers();
    const { result } = renderHook(() => useSLOTracker('slowOp', 10));

    act(() => result.current.start());
    act(() => jest.advanceTimersByTime(20));
    const report = act(() => result.current.end(true));

    expect(report.withinBudget).toBe(false);
    expect(console.warn).toHaveBeenCalledWith(
      expect.stringContaining('[SLO] slowOp exceeded budget')
    );
    jest.useRealTimers();
  });

  test('returns undefined if end called without start', () => {
    const { result } = renderHook(() => useSLOTracker('noStart', 100));
    const report = act(() => result.current.end(true));
    expect(report).toBeUndefined();
  });
});

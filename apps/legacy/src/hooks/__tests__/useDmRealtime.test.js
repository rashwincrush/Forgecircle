/**
 * useDmRealtime Hook — Unit Tests
 * FADOS V4 — @QAEngineer + @SecurityAudit
 * Date: 2026-06-16
 */

import { renderHook } from '@testing-library/react';
import { useDmRealtime } from '../useDmRealtime';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    channel: jest.fn(() => ({
      on: jest.fn().mockReturnThis(),
      subscribe: jest.fn().mockReturnThis(),
      unsubscribe: jest.fn(),
    })),
  },
}));

const mockChannel = {
  on: jest.fn().mockReturnThis(),
  subscribe: jest.fn().mockReturnThis(),
  unsubscribe: jest.fn(),
};

describe('useDmRealtime', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    supabase.channel.mockReturnValue(mockChannel);
  });

  it('does not subscribe when threadId is null', () => {
    const onMessage = jest.fn();
    renderHook(() => useDmRealtime(null, onMessage));
    expect(supabase.channel).not.toHaveBeenCalled();
  });

  it('subscribes to INSERT and UPDATE events when threadId is provided', () => {
    const onMessage = jest.fn();
    renderHook(() => useDmRealtime('thread-1', onMessage));
    expect(supabase.channel).toHaveBeenCalledTimes(1);
    expect(mockChannel.on).toHaveBeenCalledTimes(2);

    const insertCall = mockChannel.on.mock.calls.find((c) => c[1].event === 'INSERT');
    const updateCall = mockChannel.on.mock.calls.find((c) => c[1].event === 'UPDATE');
    expect(insertCall).toBeDefined();
    expect(updateCall).toBeDefined();
    expect(insertCall[1].schema).toBe('public');
    expect(insertCall[1].table).toBe('dm_messages');
    expect(insertCall[1].filter).toBe('thread_id=eq.thread-1');
  });

  it('unsubscribes on cleanup', () => {
    const onMessage = jest.fn();
    const { unmount } = renderHook(() => useDmRealtime('thread-1', onMessage));
    unmount();
    expect(mockChannel.unsubscribe).toHaveBeenCalled();
  });

  it('calls callback with new row on INSERT', () => {
    const onMessage = jest.fn();
    renderHook(() => useDmRealtime('thread-1', onMessage));

    const insertCall = mockChannel.on.mock.calls.find((c) => c[1].event === 'INSERT');
    const handler = insertCall[2];
    const payload = { new: { id: 'm1', body: 'hello', thread_id: 'thread-1' } };
    handler(payload);

    expect(onMessage).toHaveBeenCalledWith(payload.new, 'INSERT');
  });

  it('ignores events for different threads', () => {
    const onMessage = jest.fn();
    renderHook(() => useDmRealtime('thread-1', onMessage));

    const insertCall = mockChannel.on.mock.calls.find((c) => c[1].event === 'INSERT');
    const handler = insertCall[2];
    const payload = { new: { id: 'm2', body: 'hello', thread_id: 'thread-2' } };
    handler(payload);

    expect(onMessage).not.toHaveBeenCalled();
  });

  it('creates a fresh channel on each mount (unique topic)', () => {
    const onMessage = jest.fn();
    renderHook(() => useDmRealtime('thread-1', onMessage));
    const firstCall = supabase.channel.mock.calls[0][0];

    jest.clearAllMocks();
    supabase.channel.mockReturnValue(mockChannel);

    // Small delay to ensure different Date.now() values
    const start = Date.now();
    while (Date.now() === start) { /* busy-wait for next millisecond */ }

    renderHook(() => useDmRealtime('thread-1', onMessage));
    const secondCall = supabase.channel.mock.calls[0][0];

    expect(firstCall).toContain('thread-1');
    expect(secondCall).toContain('thread-1');
    // Topics should be different because they include a timestamp
    expect(firstCall).not.toBe(secondCall);
  });
});

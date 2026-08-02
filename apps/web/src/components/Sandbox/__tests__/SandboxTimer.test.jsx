/* eslint-disable testing-library/no-node-access, testing-library/no-container */

/**
 * SandboxTimer.test.jsx
 *
 * Tests the 15-minute countdown timer:
 * - Renders remaining time in MM:SS format
 * - Turns red at ≤2:00 remaining
 * - Calls onExpire when time hits 0
 */
import React from 'react';
import { render, screen, act } from '@testing-library/react';
import '@testing-library/jest-dom';

import SandboxTimer from '../SandboxTimer';

describe('SandboxTimer', () => {
  beforeEach(() => {
    jest.useFakeTimers();
    jest.spyOn(Date, 'now');
  });

  afterEach(() => {
    jest.useRealTimers();
    jest.restoreAllMocks();
  });

  test('renders remaining time in MM:SS format', () => {
    Date.now.mockReturnValue(1000000);
    const expiresAt = 1000000 + 10 * 60 * 1000; // 10 minutes from now
    render(<SandboxTimer expiresAtMs={expiresAt} onExpire={jest.fn()} />);
    expect(screen.getByText('10:00')).toBeInTheDocument();
  });

  test('shows red styling when ≤2 minutes remaining', () => {
    Date.now.mockReturnValue(1000000);
    const expiresAt = 1000000 + 90 * 1000; // 1:30 remaining
    const { container } = render(<SandboxTimer expiresAtMs={expiresAt} onExpire={jest.fn()} />);
    // The red class is on the parent div, not the span
    const timerDiv = container.querySelector('.bg-red-600');
    expect(timerDiv).toBeInTheDocument();
  });

  test('calls onExpire when time reaches 0', () => {
    Date.now.mockReturnValue(1000000);
    const onExpire = jest.fn();
    const expiresAt = 1000000 + 1000; // 1 second remaining
    render(<SandboxTimer expiresAtMs={expiresAt} onExpire={onExpire} />);

    // Advance time past expiry
    Date.now.mockReturnValue(1000000 + 2000);
    act(() => {
      jest.advanceTimersByTime(2000);
    });

    expect(onExpire).toHaveBeenCalled();
  });

  test('does not call onExpire before time reaches 0', () => {
    Date.now.mockReturnValue(1000000);
    const onExpire = jest.fn();
    const expiresAt = 1000000 + 5 * 60 * 1000; // 5 minutes
    render(<SandboxTimer expiresAtMs={expiresAt} onExpire={onExpire} />);

    act(() => {
      jest.advanceTimersByTime(1000);
    });

    expect(onExpire).not.toHaveBeenCalled();
  });

  test('clamps remaining time to 0 (no negative display)', () => {
    Date.now.mockReturnValue(1000000);
    const expiresAt = 1000000 - 5000; // already expired 5s ago
    render(<SandboxTimer expiresAtMs={expiresAt} onExpire={jest.fn()} />);
    expect(screen.getByText('0:00')).toBeInTheDocument();
  });
});

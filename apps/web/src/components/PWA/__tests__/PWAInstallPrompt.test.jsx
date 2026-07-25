/**
 * PWAInstallPrompt component tests.
 *
 * Covers:
 * - Does not render when not installable
 * - Renders banner when installable and not dismissed
 * - Dismissal persists to localStorage with 7-day cooldown key
 * - Does not re-render within the 7-day cooldown window
 * - Re-renders after the cooldown expires
 * - Install button calls prompt() and hides on acceptance
 */
import React from 'react';
import { render, screen, fireEvent, act } from '@testing-library/react';
import '@testing-library/jest-dom';

import PWAInstallPrompt from '../PWAInstallPrompt';

// Mock the pwa utility module
jest.mock('../../../utils/pwa', () => {
  const listeners = new Set();
  let installable = false;
  let promptFn = jest.fn().mockResolvedValue(true);

  return {
    getInstallPromptState: () => ({
      get isInstallable() {
        return installable;
      },
      subscribe: (cb) => {
        listeners.add(cb);
        cb({ isInstallable: installable });
        return () => listeners.delete(cb);
      },
      get prompt() {
        return promptFn;
      },
    }),
    // Test-only helpers to control state
    __setInstallable: (v) => {
      installable = v;
      listeners.forEach((cb) => cb({ isInstallable: v }));
    },
    __setPromptFn: (fn) => {
      promptFn = fn;
    },
    __reset: () => {
      installable = false;
      promptFn = jest.fn().mockResolvedValue(true);
      listeners.clear();
    },
  };
});

const pwa = require('../../../utils/pwa');

beforeEach(() => {
  pwa.__reset();
  localStorage.clear();
  jest.clearAllMocks();
});

afterEach(() => {
  pwa.__reset();
  localStorage.clear();
});

describe('PWAInstallPrompt', () => {
  test('does not render when not installable', () => {
    const { container } = render(<PWAInstallPrompt />);
    expect(container).toBeEmptyDOMElement();
  });

  test('renders banner when installable', () => {
    render(<PWAInstallPrompt />);
    act(() => pwa.__setInstallable(true));
    expect(screen.getByRole('dialog')).toBeInTheDocument();
    expect(screen.getByText('Install ForgeCircle')).toBeInTheDocument();
    expect(screen.getByText('Add to your home screen for quick access.')).toBeInTheDocument();
  });

  test('dismiss button persists to localStorage and hides banner', () => {
    render(<PWAInstallPrompt />);
    act(() => pwa.__setInstallable(true));
    expect(screen.getByRole('dialog')).toBeInTheDocument();

    fireEvent.click(screen.getByLabelText('Dismiss install prompt'));

    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
    expect(localStorage.getItem('fc:pwa-install-dismissed-at')).toBeTruthy();
  });

  test('does not render within 7-day cooldown after dismissal', () => {
    // Simulate a dismissal 1 hour ago (within cooldown)
    const oneHourAgo = Date.now() - 60 * 60 * 1000;
    localStorage.setItem('fc:pwa-install-dismissed-at', String(oneHourAgo));

    render(<PWAInstallPrompt />);
    act(() => pwa.__setInstallable(true));

    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
  });

  test('renders after 7-day cooldown expires', () => {
    // Simulate a dismissal 8 days ago (past cooldown)
    const eightDaysAgo = Date.now() - 8 * 24 * 60 * 60 * 1000;
    localStorage.setItem('fc:pwa-install-dismissed-at', String(eightDaysAgo));

    render(<PWAInstallPrompt />);
    act(() => pwa.__setInstallable(true));

    expect(screen.getByRole('dialog')).toBeInTheDocument();
  });

  test('install button calls prompt() and hides on acceptance', async () => {
    render(<PWAInstallPrompt />);
    act(() => pwa.__setInstallable(true));

    const installBtn = screen.getByText('Install');
    await act(async () => {
      fireEvent.click(installBtn);
    });

    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
  });

  test('install button does not hide if prompt is dismissed by user', async () => {
    pwa.__setPromptFn(jest.fn().mockResolvedValue(false));

    render(<PWAInstallPrompt />);
    act(() => pwa.__setInstallable(true));

    const installBtn = screen.getByText('Install');
    await act(async () => {
      fireEvent.click(installBtn);
    });

    // Banner should still be visible because install was not accepted
    expect(screen.getByRole('dialog')).toBeInTheDocument();
  });

  test('handles localStorage unavailability gracefully', () => {
    // Simulate private mode where localStorage throws
    const originalGetItem = Storage.prototype.getItem;
    Storage.prototype.getItem = jest.fn(() => {
      throw new Error('localStorage unavailable');
    });

    // Should not throw — component should render (no cooldown = show banner)
    render(<PWAInstallPrompt />);
    act(() => pwa.__setInstallable(true));

    expect(screen.getByRole('dialog')).toBeInTheDocument();

    Storage.prototype.getItem = originalGetItem;
  });
});

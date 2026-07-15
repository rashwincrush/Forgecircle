/**
 * ViewAsRoleContext — Write-Block Mutation Path Tests
 * P1-1 — @QAEngineer + @SecurityAudit
 *
 * The ViewAsRoleContext security contract states:
 *   "Fail-closed: all write operations are blocked in preview mode"
 *
 * The context exposes `isPreviewMode` which consumers must check before
 * performing any mutation. These tests verify that:
 *   1. When isPreviewMode=true, write operations are blocked (all mutation paths)
 *   2. When isPreviewMode=false, write operations proceed
 *   3. Preview auto-expires after 30 minutes (mock timers)
 *   4. exitPreview clears state
 *   5. startPreview sets previewRole and isPreviewMode
 *
 * This complements the existing ViewAsRoleContext.test.jsx which covers
 * basic start/exit/persistence. This file focuses on the WRITE-BLOCKING
 * contract across multiple mutation paths.
 */

import React, { useCallback, useState } from 'react';
import { render, screen, act, waitFor } from '@testing-library/react';
import { ViewAsRoleProvider, useViewAsRole, PREVIEW_ROLES } from '../ViewAsRoleContext';

// ─── Mocks ──────────────────────────────────────────────────────────────────

const mockUseAuth = jest.fn();

jest.mock('../../contexts/AuthContext', () => ({
  useAuth: () => mockUseAuth(),
  BASE_PERMISSIONS: {
    admin: ['access:all'],
    super_admin: ['access:all', 'manage_settings'],
    alumni: ['access:dashboard', 'view:jobs', 'access:profile_settings'],
    student: ['access:dashboard', 'view:jobs', 'access:profile_settings'],
    employer: ['access:dashboard', 'view:jobs', 'post:jobs'],
    placement_officer: ['access:dashboard', 'manage:placement_drives'],
  },
}));

jest.mock('../../utils/supabase', () => ({
  supabase: {
    from: jest.fn(() => ({
      insert: jest.fn(() => Promise.resolve({ error: null })),
    })),
  },
}));

jest.mock('../../utils/logger', () => ({
  log: jest.fn(),
  warn: jest.fn(),
  error: jest.fn(),
}));

// ─── Test consumer with write-guard ─────────────────────────────────────────

/**
 * A test consumer that simulates the write-blocking pattern consumers should use.
 * It wraps every mutation in a guard that checks `isPreviewMode` and throws
 * if a write is attempted during preview.
 */
const WriteGuardConsumer = () => {
  const { previewRole, isPreviewMode, effectiveRole, realRole, startPreview, exitPreview, previewDurationMs } = useViewAsRole();
  const [results, setResults] = useState({});

  // Simulated write operations — each checks isPreviewMode before executing
  const attemptWrite = useCallback(
    (operationName) => {
      if (isPreviewMode) {
        return { blocked: true, operation: operationName, reason: 'Write blocked in preview mode' };
      }
      return { blocked: false, operation: operationName, reason: null };
    },
    [isPreviewMode]
  );

  // Exercise multiple mutation paths
  const mutations = {
    postJob: () => attemptWrite('post_job'),
    updateProfile: () => attemptWrite('update_profile'),
    sendMessage: () => attemptWrite('send_message'),
    deleteAccount: () => attemptWrite('delete_account'),
    acceptConnection: () => attemptWrite('accept_connection'),
    createEvent: () => attemptWrite('create_event'),
    submitApplication: () => attemptWrite('submit_application'),
    updateSettings: () => attemptWrite('update_settings'),
  };

  const runMutation = (key) => {
    const result = mutations[key]();
    setResults((prev) => ({ ...prev, [key]: result }));
  };

  return (
    <div>
      <span data-testid="preview-role">{previewRole || 'none'}</span>
      <span data-testid="is-preview">{String(isPreviewMode)}</span>
      <span data-testid="effective-role">{effectiveRole}</span>
      <span data-testid="real-role">{realRole}</span>
      <span data-testid="preview-duration">{previewDurationMs}</span>
      <button data-testid="start-alumni" onClick={() => startPreview('alumni')}>Start Alumni</button>
      <button data-testid="start-employer" onClick={() => startPreview('employer')}>Start Employer</button>
      <button data-testid="start-student" onClick={() => startPreview('student')}>Start Student</button>
      <button data-testid="exit" onClick={exitPreview}>Exit</button>
      {/* Buttons to trigger each mutation path */}
      {Object.keys(mutations).map((key) => (
        <button key={key} data-testid={`mutate-${key}`} onClick={() => runMutation(key)}>
          {key}
        </button>
      ))}
      {/* Result display elements — rendered via React state to avoid stale DOM */}
      {Object.entries(results).map(([key, result]) => (
        <div key={key} data-testid={`result-${key}`} data-result={JSON.stringify(result)} />
      ))}
    </div>
  );
};

// ─── Tests ──────────────────────────────────────────────────────────────────

describe('P1-1 — ViewAsRole write-block across mutation paths', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    sessionStorage.clear();
    jest.useRealTimers();
    mockUseAuth.mockReturnValue({
      getUserRole: () => 'super_admin',
      user: { id: 'test-admin-id' },
    });
  });

  afterEach(() => {
    jest.useRealTimers();
  });

  // ── startPreview sets state ───────────────────────────────────────────────
  describe('startPreview', () => {
    it('sets previewRole and isPreviewMode=true', () => {
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      expect(screen.getByTestId('is-preview').textContent).toBe('false');

      act(() => { screen.getByTestId('start-alumni').click(); });

      expect(screen.getByTestId('preview-role').textContent).toBe('alumni');
      expect(screen.getByTestId('is-preview').textContent).toBe('true');
      expect(screen.getByTestId('effective-role').textContent).toBe('alumni');
      expect(screen.getByTestId('real-role').textContent).toBe('super_admin');
    });

    it('sets previewRole for employer role', () => {
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      act(() => { screen.getByTestId('start-employer').click(); });
      expect(screen.getByTestId('preview-role').textContent).toBe('employer');
      expect(screen.getByTestId('is-preview').textContent).toBe('true');
    });

    it('sets previewRole for student role', () => {
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      act(() => { screen.getByTestId('start-student').click(); });
      expect(screen.getByTestId('preview-role').textContent).toBe('student');
      expect(screen.getByTestId('is-preview').textContent).toBe('true');
    });

    it('does not start preview for non-super_admin', () => {
      mockUseAuth.mockReturnValue({
        getUserRole: () => 'admin',
        user: { id: 'test-admin-id' },
      });
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      act(() => { screen.getByTestId('start-alumni').click(); });
      expect(screen.getByTestId('is-preview').textContent).toBe('false');
    });
  });

  // ── Write blocking when isPreviewMode=true ────────────────────────────────
  describe('write operations are blocked when isPreviewMode=true', () => {
    const MUTATION_PATHS = [
      'postJob',
      'updateProfile',
      'sendMessage',
      'deleteAccount',
      'acceptConnection',
      'createEvent',
      'submitApplication',
      'updateSettings',
    ];

    beforeEach(() => {
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      act(() => { screen.getByTestId('start-alumni').click(); });
      expect(screen.getByTestId('is-preview').textContent).toBe('true');
    });

    test.each(MUTATION_PATHS)('blocks mutation path: %s', (mutation) => {
      act(() => { screen.getByTestId(`mutate-${mutation}`).click(); });
      const resultEl = screen.getByTestId(`result-${mutation}`);
      const result = JSON.parse(resultEl.getAttribute('data-result'));
      expect(result.blocked).toBe(true);
      expect(result.reason).toBe('Write blocked in preview mode');
    });
  });

  // ── Write operations proceed when isPreviewMode=false ─────────────────────
  describe('write operations proceed when isPreviewMode=false', () => {
    const MUTATION_PATHS = [
      'postJob',
      'updateProfile',
      'sendMessage',
      'deleteAccount',
      'acceptConnection',
      'createEvent',
      'submitApplication',
      'updateSettings',
    ];

    beforeEach(() => {
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      expect(screen.getByTestId('is-preview').textContent).toBe('false');
    });

    test.each(MUTATION_PATHS)('allows mutation path: %s', (mutation) => {
      act(() => { screen.getByTestId(`mutate-${mutation}`).click(); });
      const resultEl = screen.getByTestId(`result-${mutation}`);
      const result = JSON.parse(resultEl.getAttribute('data-result'));
      expect(result.blocked).toBe(false);
      expect(result.reason).toBeNull();
    });
  });

  // ── exitPreview clears state ──────────────────────────────────────────────
  describe('exitPreview clears state', () => {
    it('clears previewRole and isPreviewMode', () => {
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      act(() => { screen.getByTestId('start-alumni').click(); });
      expect(screen.getByTestId('is-preview').textContent).toBe('true');

      act(() => { screen.getByTestId('exit').click(); });

      expect(screen.getByTestId('preview-role').textContent).toBe('none');
      expect(screen.getByTestId('is-preview').textContent).toBe('false');
      expect(screen.getByTestId('effective-role').textContent).toBe('super_admin');
    });

    it('clears sessionStorage on exit', () => {
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      act(() => { screen.getByTestId('start-alumni').click(); });
      expect(sessionStorage.getItem('FC_VIEW_AS_ROLE')).toBeTruthy();

      act(() => { screen.getByTestId('exit').click(); });

      expect(sessionStorage.getItem('FC_VIEW_AS_ROLE')).toBeNull();
    });

    it('writes are unblocked after exit', () => {
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      act(() => { screen.getByTestId('start-alumni').click(); });
      act(() => { screen.getByTestId('mutate-postJob').click(); });
      let result = JSON.parse(screen.getByTestId('result-postJob').getAttribute('data-result'));
      expect(result.blocked).toBe(true);

      act(() => { screen.getByTestId('exit').click(); });
      expect(screen.getByTestId('is-preview').textContent).toBe('false');

      act(() => { screen.getByTestId('mutate-postJob').click(); });
      result = JSON.parse(screen.getByTestId('result-postJob').getAttribute('data-result'));
      expect(result.blocked).toBe(false);
    });
  });

  // ── Auto-expiry after 30 minutes ──────────────────────────────────────────
  describe('preview auto-expires after 30 minutes', () => {
    it('exposes 30-minute duration constant', () => {
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);
      expect(screen.getByTestId('preview-duration').textContent).toBe(String(30 * 60 * 1000));
    });

    it('auto-expires after 30 minutes (mock timers)', async () => {
      jest.useFakeTimers();
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);

      act(() => { screen.getByTestId('start-alumni').click(); });
      expect(screen.getByTestId('is-preview').textContent).toBe('true');

      // Advance time by 29 minutes — should still be in preview
      act(() => { jest.advanceTimersByTime(29 * 60 * 1000); });
      expect(screen.getByTestId('is-preview').textContent).toBe('true');

      // Advance the remaining 1 minute — should auto-expire
      act(() => { jest.advanceTimersByTime(1 * 60 * 1000 + 100); });

      await waitFor(() => {
        expect(screen.getByTestId('is-preview').textContent).toBe('false');
      });
      expect(screen.getByTestId('preview-role').textContent).toBe('none');
    });

    it('clears sessionStorage on auto-expiry', async () => {
      jest.useFakeTimers();
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);

      act(() => { screen.getByTestId('start-alumni').click(); });
      expect(sessionStorage.getItem('FC_VIEW_AS_ROLE')).toBeTruthy();

      act(() => { jest.advanceTimersByTime(30 * 60 * 1000 + 100); });

      await waitFor(() => {
        expect(sessionStorage.getItem('FC_VIEW_AS_ROLE')).toBeNull();
      });
    });

    it('writes are unblocked after auto-expiry', async () => {
      jest.useFakeTimers();
      render(<ViewAsRoleProvider><WriteGuardConsumer /></ViewAsRoleProvider>);

      act(() => { screen.getByTestId('start-alumni').click(); });
      act(() => { screen.getByTestId('mutate-sendMessage').click(); });
      let result = JSON.parse(screen.getByTestId('result-sendMessage').getAttribute('data-result'));
      expect(result.blocked).toBe(true);

      act(() => { jest.advanceTimersByTime(30 * 60 * 1000 + 100); });

      await waitFor(() => {
        expect(screen.getByTestId('is-preview').textContent).toBe('false');
      });

      act(() => { screen.getByTestId('mutate-sendMessage').click(); });
      result = JSON.parse(screen.getByTestId('result-sendMessage').getAttribute('data-result'));
      expect(result.blocked).toBe(false);
    });
  });

  // ── PREVIEW_ROLES sanity ──────────────────────────────────────────────────
  describe('PREVIEW_ROLES', () => {
    it('includes all expected preview roles', () => {
      const keys = PREVIEW_ROLES.map((r) => r.key);
      expect(keys).toContain('admin');
      expect(keys).toContain('super_admin');
      expect(keys).toContain('alumni');
      expect(keys).toContain('student');
      expect(keys).toContain('employer');
      expect(keys).toContain('placement_officer');
      expect(keys).toContain('mentor');
    });
  });
});

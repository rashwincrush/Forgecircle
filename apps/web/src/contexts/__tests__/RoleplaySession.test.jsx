/**
 * @fileoverview Roleplay session tests — P2-1 + P2-2
 * P2-1: Roleplay session restoration after page refresh not tested
 * P2-2: Concurrent roleplay sessions (multiple tabs) not tested
 * Personas: @QAEngineer
 *
 * Verifies:
 * - Session restoration after page refresh (in-memory only, not persisted)
 * - Roleplay state is cleared on refresh if not persisted
 * - Concurrent roleplay sessions (second startRoleplay blocked while switching)
 * - exitRoleplay restores original session
 * - Error handling when edge function fails
 * - non-super_admin cannot start roleplay
 */

import React from 'react';
import { render, screen, act, waitFor } from '@testing-library/react';
import { RoleplayProvider, useRoleplay, ACTIVITY_TYPES } from '../RoleplayContext';

// ─── Mocks ────────────────────────────────────────────────────────────────

const mockUseAuth = jest.fn();

jest.mock('../../contexts/AuthContext', () => ({
  useAuth: () => mockUseAuth(),
}));

const mockGetSession = jest.fn();
const mockSetSession = jest.fn();
const mockInvoke = jest.fn();

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: {
      getSession: (...args) => mockGetSession(...args),
      setSession: (...args) => mockSetSession(...args),
    },
    functions: {
      invoke: (...args) => mockInvoke(...args),
    },
    channel: jest.fn(),
    removeChannel: jest.fn(),
  },
}));

jest.mock('../../utils/emailService', () => ({
  setRoleplayActive: jest.fn(),
}));

jest.mock('../../utils/logger', () => ({
  info: jest.fn(),
  warn: jest.fn(),
  error: jest.fn(),
}));

// Provide test personas (source config is intentionally empty post-purge)
const TEST_PERSONAS = [
  {
    id: 'student-test',
    label: 'Student Persona',
    email: 'student-test@forgecircle.in',
    role: 'student',
    tenantId: '00000000-0000-0000-0000-000000000001',
    tenantLabel: 'Test Tenant',
    approvalStatus: 'approved',
    plan: 'starter',
    color: '#3b82f6',
    description: 'Tests student workflows',
  },
  {
    id: 'employer-test',
    label: 'Employer Persona',
    email: 'employer-test@forgecircle.in',
    role: 'employer',
    tenantId: '00000000-0000-0000-0000-000000000001',
    tenantLabel: 'Test Tenant',
    approvalStatus: 'approved',
    plan: 'plus',
    color: '#10b981',
    description: 'Tests employer workflows',
  },
];

jest.mock('../../components/Founder/personas.config', () => ({
  PERSONAS: TEST_PERSONAS,
  getPersonaById: (id) => TEST_PERSONAS.find((p) => p.id === id),
  getPersonaByEmail: (email) => TEST_PERSONAS.find((p) => p.email === email),
}));

// ─── Test consumer ────────────────────────────────────────────────────────

const TestConsumer = () => {
  const { isRoleplaying, activePersona, switching, error, startRoleplay, exitRoleplay } = useRoleplay();
  return (
    <div>
      <span data-testid="is-roleplaying">{String(isRoleplaying)}</span>
      <span data-testid="active-persona">{activePersona?.id || 'none'}</span>
      <span data-testid="switching">{String(switching)}</span>
      <span data-testid="error">{error || 'none'}</span>
      <button data-testid="start-student" onClick={() => startRoleplay('student-test')}>
        Start Student
      </button>
      <button data-testid="start-employer" onClick={() => startRoleplay('employer-test')}>
        Start Employer
      </button>
      <button data-testid="exit" onClick={() => exitRoleplay()}>
        Exit
      </button>
    </div>
  );
};

const ORIGINAL_SESSION = {
  access_token: 'orig-access-token',
  refresh_token: 'orig-refresh-token',
};
const PERSONA_SESSION = {
  access_token: 'persona-access-token',
  refresh_token: 'persona-refresh-token',
};

function setupAuth(role = 'super_admin') {
  mockUseAuth.mockReturnValue({
    user: { id: 'founder-1', email: 'founder@forgecircle.in' },
    getUserRole: () => role,
  });
}

function setupSwapSuccess() {
  mockGetSession.mockResolvedValue({ data: { session: ORIGINAL_SESSION } });
  mockInvoke.mockResolvedValue({
    data: PERSONA_SESSION,
    error: null,
  });
  mockSetSession.mockResolvedValue({ error: null });
}

// ─── Tests ────────────────────────────────────────────────────────────────

describe('RoleplayContext — P2-1 session restoration + P2-2 concurrent sessions', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    sessionStorage.clear();
    localStorage.clear();
    setupAuth('super_admin');
    setupSwapSuccess();
  });

  // P2-1: session restoration after page refresh — state is in-memory only,
  // so a refresh (re-mount) must clear isRoleplaying. Nothing is persisted to
  // sessionStorage/localStorage.
  test('P2-1: roleplay state is NOT persisted to storage (in-memory only)', async () => {
    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-student').click();
    });

    await waitFor(() => expect(screen.getByTestId('is-roleplaying').textContent).toBe('true'));

    // Original session tokens must never be written to web storage
    expect(sessionStorage.getItem('fc_roleplay_session')).toBeNull();
    expect(localStorage.getItem('fc_roleplay_session')).toBeNull();
    expect(sessionStorage.getItem('originalSession')).toBeNull();
    expect(localStorage.getItem('originalSession')).toBeNull();
  });

  test('P2-1: after page refresh (re-mount), roleplay state is cleared', async () => {
    const { unmount } = render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-student').click();
    });
    await waitFor(() => expect(screen.getByTestId('is-roleplaying').textContent).toBe('true'));

    // Simulate a page refresh: unmount + remount the provider (refs reset)
    unmount();
    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    // State is in-memory only — after refresh the founder is no longer marked
    // as roleplaying even though Supabase may still hold the test-account session.
    expect(screen.getByTestId('is-roleplaying').textContent).toBe('false');
    expect(screen.getByTestId('active-persona').textContent).toBe('none');
  });

  test('P2-1: roleplay state cleared on refresh if not persisted (no storage keys written)', async () => {
    const { unmount } = render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-student').click();
    });
    await waitFor(() => expect(screen.getByTestId('is-roleplaying').textContent).toBe('true'));

    unmount();

    // Confirm no persistence mechanism was used that would survive refresh
    expect(sessionStorage.length).toBe(0);
    expect(localStorage.length).toBe(0);
  });

  // P2-2: concurrent roleplay sessions — a second startRoleplay while the
  // first is still switching must be ignored (the `switching` guard).
  test('P2-2: concurrent startRoleplay calls — second is blocked while switching', async () => {
    let resolveFirstInvoke;
    mockGetSession.mockResolvedValue({ data: { session: ORIGINAL_SESSION } });
    mockInvoke.mockImplementation(
      () =>
        new Promise((resolve) => {
          resolveFirstInvoke = () => resolve({ data: PERSONA_SESSION, error: null });
        })
    );
    mockSetSession.mockResolvedValue({ error: null });

    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    // Kick off first start (will hang on invoke)
    act(() => {
      screen.getByTestId('start-student').click();
    });

    await waitFor(() => expect(screen.getByTestId('switching').textContent).toBe('true'));

    // Second concurrent start must be a no-op (switching guard)
    await act(async () => {
      await screen.getByTestId('start-employer').click();
    });

    // Employer persona must not have been activated
    expect(screen.getByTestId('active-persona').textContent).not.toBe('employer-test');

    // Resolve the first invoke and confirm student persona wins
    await act(async () => {
      resolveFirstInvoke();
    });
    await waitFor(() => expect(screen.getByTestId('active-persona').textContent).toBe('student-test'));
  });

  test('P2-2: starting a second persona after exit is allowed', async () => {
    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-student').click();
    });
    await waitFor(() => expect(screen.getByTestId('active-persona').textContent).toBe('student-test'));

    await act(async () => {
      await screen.getByTestId('exit').click();
    });
    await waitFor(() => expect(screen.getByTestId('is-roleplaying').textContent).toBe('false'));

    // Re-mock for second swap
    mockInvoke.mockResolvedValue({ data: PERSONA_SESSION, error: null });
    await act(async () => {
      await screen.getByTestId('start-employer').click();
    });
    await waitFor(() => expect(screen.getByTestId('active-persona').textContent).toBe('employer-test'));
  });

  // exitRoleplay restores the original session from the in-memory ref
  test('exitRoleplay restores original session tokens', async () => {
    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-student').click();
    });
    await waitFor(() => expect(screen.getByTestId('is-roleplaying').textContent).toBe('true'));

    // setSession was called with persona tokens during start
    expect(mockSetSession).toHaveBeenCalledWith(PERSONA_SESSION);

    await act(async () => {
      await screen.getByTestId('exit').click();
    });
    await waitFor(() => expect(screen.getByTestId('is-roleplaying').textContent).toBe('false'));

    // On exit, setSession must be called with the ORIGINAL tokens (restoration)
    expect(mockSetSession).toHaveBeenLastCalledWith(ORIGINAL_SESSION);
  });

  test('exitRoleplay is a no-op when not roleplaying', async () => {
    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('exit').click();
    });

    expect(screen.getByTestId('is-roleplaying').textContent).toBe('false');
    expect(mockSetSession).not.toHaveBeenCalled();
  });

  // Error handling when the edge function fails
  test('P2-1: edge function failure sets error and does not activate roleplay', async () => {
    mockInvoke.mockResolvedValue({
      data: null,
      error: { message: 'Edge Function returned 401' },
    });

    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-student').click();
    });

    await waitFor(() => expect(screen.getByTestId('error').textContent).not.toBe('none'));
    expect(screen.getByTestId('is-roleplaying').textContent).toBe('false');
    expect(screen.getByTestId('active-persona').textContent).toBe('none');
  });

  test('P2-1: edge function returning no access_token is treated as failure', async () => {
    mockInvoke.mockResolvedValue({ data: {}, error: null });

    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-student').click();
    });

    await waitFor(() => expect(screen.getByTestId('error').textContent).not.toBe('none'));
    expect(screen.getByTestId('is-roleplaying').textContent).toBe('false');
  });

  test('P2-1: setSession error during start is surfaced and roleplay not activated', async () => {
    mockSetSession.mockResolvedValue({ error: { message: 'Invalid token' } });

    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-student').click();
    });

    await waitFor(() => expect(screen.getByTestId('error').textContent).not.toBe('none'));
    expect(screen.getByTestId('is-roleplaying').textContent).toBe('false');
  });

  // Security: only super_admin can start roleplay
  test('non-super_admin cannot start roleplay', async () => {
    setupAuth('admin');

    render(
      <RoleplayProvider>
        <TestConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-student').click();
    });

    expect(screen.getByTestId('is-roleplaying').textContent).toBe('false');
    expect(screen.getByTestId('error').textContent).toContain('super_admin');
    expect(mockInvoke).not.toHaveBeenCalled();
  });

  test('unknown persona id sets error and does not invoke edge function', async () => {
    const BadConsumer = () => {
      const { startRoleplay } = useRoleplay();
      return <button data-testid="start-bad" onClick={() => startRoleplay('does-not-exist')}>Bad</button>;
    };

    render(
      <RoleplayProvider>
        <BadConsumer />
      </RoleplayProvider>
    );

    await act(async () => {
      await screen.getByTestId('start-bad').click();
    });

    expect(mockInvoke).not.toHaveBeenCalled();
  });

  test('ACTIVITY_TYPES exports expected entry types', () => {
    expect(ACTIVITY_TYPES.ROLEPLAY_START).toBe('roleplay_start');
    expect(ACTIVITY_TYPES.ROLEPLAY_EXIT).toBe('roleplay_exit');
    expect(ACTIVITY_TYPES.ERROR).toBe('error');
  });
});

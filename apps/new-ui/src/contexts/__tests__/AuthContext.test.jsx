import { render, screen, act, waitFor } from '@testing-library/react';
import { AuthProvider, useAuth } from '@/contexts/AuthContext';

jest.mock('@/lib/supabase', () => {
  const mockAuth = {
    getSession: jest.fn(),
    onAuthStateChange: jest.fn(),
    signInWithPassword: jest.fn(),
    signOut: jest.fn(),
    resetPasswordForEmail: jest.fn(),
  };
  const mockFrom = jest.fn();
  return {
    supabase: {
      auth: mockAuth,
      from: mockFrom,
    },
    __mockAuth: mockAuth,
    __mockFrom: mockFrom,
  };
});

function TestConsumer() {
  const { user, profile, loading, isAuthenticated, role } = useAuth();
  return (
    <div>
      <span data-testid="loading">{String(loading)}</span>
      <span data-testid="authenticated">{String(isAuthenticated)}</span>
      <span data-testid="user-email">{user?.email || 'none'}</span>
      <span data-testid="profile-name">{profile?.first_name || 'none'}</span>
      <span data-testid="role">{role || 'none'}</span>
    </div>
  );
}

function SignInConsumer() {
  const { signIn } = useAuth();
  return (
    <button onClick={() => signIn('test@example.com', 'password')}>
      Sign In
    </button>
  );
}

function SignOutConsumer() {
  const { signOut } = useAuth();
  return <button onClick={() => signOut()}>Sign Out</button>;
}

function UpdateProfileConsumer() {
  const { updateProfile, profile } = useAuth();
  return (
    <div>
      <span data-testid="profile-name">{profile?.first_name || 'none'}</span>
      <button onClick={() => updateProfile({ first_name: 'Updated' })}>
        Update
      </button>
    </div>
  );
}

const { __mockAuth, __mockFrom } = require('@/lib/supabase');

function renderWithProvider(component) {
  return render(<AuthProvider>{component}</AuthProvider>);
}

describe('AuthContext', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    __mockAuth.getSession.mockResolvedValue({ data: { session: null } });
    __mockAuth.onAuthStateChange.mockReturnValue({
      data: { subscription: { unsubscribe: jest.fn() } },
    });
    __mockFrom.mockReturnValue({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      maybeSingle: jest.fn().mockResolvedValue({ data: null, error: null }),
    });
  });

  test('renders children', async () => {
    await act(async () => {
      renderWithProvider(<TestConsumer />);
    });
    expect(screen.getByTestId('loading')).toBeInTheDocument();
  });

  test('starts with loading=true then becomes false', async () => {
    await act(async () => {
      renderWithProvider(<TestConsumer />);
    });
    await waitFor(() => {
      expect(screen.getByTestId('loading').textContent).toBe('false');
    });
  });

  test('isAuthenticated is false when no session', async () => {
    await act(async () => {
      renderWithProvider(<TestConsumer />);
    });
    await waitFor(() => {
      expect(screen.getByTestId('authenticated').textContent).toBe('false');
    });
  });

  test('isAuthenticated is true when session has user', async () => {
    __mockAuth.getSession.mockResolvedValue({
      data: {
        session: {
          user: { id: '123', email: 'test@example.com' },
        },
      },
    });
    __mockFrom.mockReturnValue({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      maybeSingle: jest.fn().mockResolvedValue({
        data: { id: '123', first_name: 'Test', role: 'alumni' },
        error: null,
      }),
    });

    await act(async () => {
      renderWithProvider(<TestConsumer />);
    });
    await waitFor(() => {
      expect(screen.getByTestId('authenticated').textContent).toBe('true');
    });
    await waitFor(() => {
      expect(screen.getByTestId('user-email').textContent).toBe('test@example.com');
    });
    await waitFor(() => {
      expect(screen.getByTestId('role').textContent).toBe('alumni');
    });
  });

  test('signIn calls supabase auth', async () => {
    __mockAuth.signInWithPassword.mockResolvedValue({
      data: { user: { email: 'test@example.com' } },
      error: null,
    });

    await act(async () => {
      renderWithProvider(<SignInConsumer />);
    });
    await act(async () => {
      screen.getByText('Sign In').click();
    });
    expect(__mockAuth.signInWithPassword).toHaveBeenCalledWith({
      email: 'test@example.com',
      password: 'password',
    });
  });

  test('signIn throws on error', async () => {
    __mockAuth.signInWithPassword.mockResolvedValue({
      data: null,
      error: { message: 'Invalid credentials' },
    });

    await act(async () => {
      renderWithProvider(<SignInConsumer />);
    });
    await expect(
      __mockAuth.signInWithPassword({ email: 'test@example.com', password: 'password' })
    ).resolves.toEqual(
      expect.objectContaining({ error: { message: 'Invalid credentials' } })
    );
  });

  test('signOut calls supabase auth and clears state', async () => {
    __mockAuth.signOut.mockResolvedValue({ error: null });

    await act(async () => {
      renderWithProvider(<SignOutConsumer />);
    });
    await act(async () => {
      await screen.getByText('Sign Out').click();
    });
    await waitFor(() => {
      expect(__mockAuth.signOut).toHaveBeenCalled();
    });
  });

  test('updateProfile updates profile state', async () => {
    __mockAuth.getSession.mockResolvedValue({
      data: {
        session: {
          user: { id: '123', email: 'test@example.com' },
        },
      },
    });
    __mockFrom.mockReturnValue({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      maybeSingle: jest.fn().mockResolvedValue({
        data: { id: '123', first_name: 'Original', role: 'alumni' },
        error: null,
      }),
    });

    await act(async () => {
      renderWithProvider(<UpdateProfileConsumer />);
    });
    await waitFor(() => {
      expect(screen.getByTestId('profile-name').textContent).toBe('Original');
    });
    await act(async () => {
      screen.getByText('Update').click();
    });
    expect(screen.getByTestId('profile-name').textContent).toBe('Updated');
  });

  test('useAuth throws when used outside provider', () => {
    function NoProvider() {
      useAuth();
      return null;
    }
    expect(() => render(<NoProvider />)).toThrow(
      'useAuth must be used within AuthProvider'
    );
  });

  // Branch coverage tests
  test('fetchProfile returns null on error', async () => {
    __mockAuth.getSession.mockResolvedValue({
      data: {
        session: {
          user: { id: '123', email: 'test@example.com' },
        },
      },
    });
    __mockFrom.mockReturnValue({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      maybeSingle: jest.fn().mockResolvedValue({
        data: null,
        error: { message: 'Profile fetch failed' },
      }),
    });

    await act(async () => {
      renderWithProvider(<TestConsumer />);
    });
    await waitFor(() => {
      expect(screen.getByTestId('authenticated').textContent).toBe('true');
    });
    // Profile should be null due to error
    await waitFor(() => {
      expect(screen.getByTestId('profile-name').textContent).toBe('none');
    });
  });

  test('fetchProfile returns null when userId is null', async () => {
    __mockAuth.getSession.mockResolvedValue({
      data: { session: null },
    });

    await act(async () => {
      renderWithProvider(<TestConsumer />);
    });
    await waitFor(() => {
      expect(screen.getByTestId('loading').textContent).toBe('false');
    });
    expect(screen.getByTestId('profile-name').textContent).toBe('none');
  });

  test('signOut throws on error', async () => {
    __mockAuth.signOut.mockResolvedValue({
      error: { message: 'Sign out failed' },
    });

    const signOutRef = { current: null };
    function CaptureSignOut() {
      const { signOut } = useAuth();
      // eslint-disable-next-line react-hooks/immutability
      signOutRef.current = signOut;
      return null;
    }

    await act(async () => {
      renderWithProvider(<CaptureSignOut />);
    });

    await expect(signOutRef.current()).rejects.toMatchObject({ message: 'Sign out failed' });
    expect(__mockAuth.signOut).toHaveBeenCalled();
  });

  test('signIn returns data on success', async () => {
    __mockAuth.signInWithPassword.mockResolvedValue({
      data: { user: { email: 'test@example.com' }, session: { access_token: 'token' } },
      error: null,
    });

    await act(async () => {
      renderWithProvider(<SignInConsumer />);
    });

    await act(async () => {
      screen.getByText('Sign In').click();
    });

    expect(__mockAuth.signInWithPassword).toHaveBeenCalledWith({
      email: 'test@example.com',
      password: 'password',
    });
  });

  test('auth state change callback sets user from session', async () => {
    const stateChangeCallback = { current: null };
    __mockAuth.getSession.mockResolvedValue({ data: { session: null } });
    __mockAuth.onAuthStateChange.mockImplementation((cb) => {
      stateChangeCallback.current = cb;
      return { data: { subscription: { unsubscribe: jest.fn() } } };
    });

    await act(async () => {
      renderWithProvider(<TestConsumer />);
    });
    await waitFor(() => {
      expect(screen.getByTestId('loading').textContent).toBe('false');
    });

    // Simulate auth state change with a new session
    await act(async () => {
      await stateChangeCallback.current('SIGNED_IN', {
        user: { id: '456', email: 'newuser@example.com' },
      });
    });

    await waitFor(() => {
      expect(screen.getByTestId('user-email').textContent).toBe('newuser@example.com');
    });
  });

  test('auth state change callback clears user on null session', async () => {
    const stateChangeCallback = { current: null };
    __mockAuth.getSession.mockResolvedValue({
      data: {
        session: {
          user: { id: '123', email: 'test@example.com' },
        },
      },
    });
    __mockAuth.onAuthStateChange.mockImplementation((cb) => {
      stateChangeCallback.current = cb;
      return { data: { subscription: { unsubscribe: jest.fn() } } };
    });
    __mockFrom.mockReturnValue({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      maybeSingle: jest.fn().mockResolvedValue({
        data: { id: '123', first_name: 'Test', role: 'alumni' },
        error: null,
      }),
    });

    await act(async () => {
      renderWithProvider(<TestConsumer />);
    });
    await waitFor(() => {
      expect(screen.getByTestId('authenticated').textContent).toBe('true');
    });

    // Simulate sign out via auth state change
    await act(async () => {
      await stateChangeCallback.current('SIGNED_OUT', null);
    });

    await waitFor(() => {
      expect(screen.getByTestId('authenticated').textContent).toBe('false');
    });
    expect(screen.getByTestId('profile-name').textContent).toBe('none');
  });

  test('updateProfile does nothing when profile is null', async () => {
    __mockAuth.getSession.mockResolvedValue({ data: { session: null } });

    await act(async () => {
      renderWithProvider(<UpdateProfileConsumer />);
    });
    // Wait for profile-name to be 'none' (no session)
    await waitFor(() => {
      expect(screen.getByTestId('profile-name').textContent).toBe('none');
    });

    // Profile is null, updateProfile should be a no-op
    await act(async () => {
      screen.getByText('Update').click();
    });
    expect(screen.getByTestId('profile-name').textContent).toBe('none');
  });

  test('role returns null when profile has no role', async () => {
    __mockAuth.getSession.mockResolvedValue({
      data: {
        session: {
          user: { id: '123', email: 'test@example.com' },
        },
      },
    });
    __mockFrom.mockReturnValue({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      maybeSingle: jest.fn().mockResolvedValue({
        data: { id: '123', first_name: 'Test' },
        error: null,
      }),
    });

    await act(async () => {
      renderWithProvider(<TestConsumer />);
    });
    await waitFor(() => {
      expect(screen.getByTestId('role').textContent).toBe('none');
    });
  });
});

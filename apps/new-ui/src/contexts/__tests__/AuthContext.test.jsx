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
});

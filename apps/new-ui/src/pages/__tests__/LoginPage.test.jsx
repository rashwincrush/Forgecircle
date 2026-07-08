import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { AuthContext } from '@/contexts/AuthContext';
import { ToastProvider } from '@/components/Toast';
import LoginPage from '@/pages/LoginPage';

jest.mock('@/lib/supabase', () => ({
  supabase: {
    auth: {
      resetPasswordForEmail: jest.fn(),
    },
  },
}));

const { supabase } = require('@/lib/supabase');

function renderLoginPage(authValue) {
  const mockNavigate = jest.fn();
  jest.mock('react-router-dom', () => ({
    ...jest.requireActual('react-router-dom'),
    useNavigate: () => mockNavigate,
  }));

  return {
    ...render(
      <MemoryRouter>
        <AuthContext.Provider value={authValue}>
          <ToastProvider>
            <LoginPage />
          </ToastProvider>
        </AuthContext.Provider>
      </MemoryRouter>
    ),
    mockNavigate,
  };
}

const defaultAuth = {
  user: null,
  profile: null,
  loading: false,
  isAuthenticated: false,
  role: null,
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

describe('LoginPage', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    supabase.auth.resetPasswordForEmail.mockResolvedValue({ error: null });
  });

  test('renders ForgeCircle title', () => {
    renderLoginPage(defaultAuth);
    expect(screen.getByText('ForgeCircle')).toBeInTheDocument();
  });

  test('renders email input', () => {
    renderLoginPage(defaultAuth);
    expect(screen.getByLabelText('Email')).toBeInTheDocument();
  });

  test('renders password input', () => {
    renderLoginPage(defaultAuth);
    expect(screen.getByLabelText('Password')).toBeInTheDocument();
  });

  test('renders Sign in button', () => {
    renderLoginPage(defaultAuth);
    expect(screen.getByRole('button', { name: /Sign in/i })).toBeInTheDocument();
  });

  test('renders Forgot password link', () => {
    renderLoginPage(defaultAuth);
    expect(screen.getByText('Forgot password?')).toBeInTheDocument();
  });

  test('renders Back to home link', () => {
    renderLoginPage(defaultAuth);
    expect(screen.getByText(/Back to home/)).toBeInTheDocument();
  });

  test('switches to reset mode on Forgot password click', () => {
    renderLoginPage(defaultAuth);
    fireEvent.click(screen.getByText('Forgot password?'));
    expect(screen.getByText('Reset Password')).toBeInTheDocument();
    expect(screen.getByText('Send Reset Link')).toBeInTheDocument();
  });

  test('shows Back to Sign In in reset mode', () => {
    renderLoginPage(defaultAuth);
    fireEvent.click(screen.getByText('Forgot password?'));
    expect(screen.getByText('Back to Sign In')).toBeInTheDocument();
  });

  test('returns to signin mode on Back to Sign In click', () => {
    renderLoginPage(defaultAuth);
    fireEvent.click(screen.getByText('Forgot password?'));
    expect(screen.getByText('Reset Password')).toBeInTheDocument();
    fireEvent.click(screen.getByText('Back to Sign In'));
    expect(screen.queryByText('Reset Password')).not.toBeInTheDocument();
    expect(screen.getByText('ForgeCircle')).toBeInTheDocument();
  });

  test('calls signIn on form submit', async () => {
    const signIn = jest.fn().mockResolvedValue({});
    renderLoginPage({ ...defaultAuth, signIn });

    fireEvent.change(screen.getByLabelText('Email'), {
      target: { value: 'test@example.com' },
    });
    fireEvent.change(screen.getByLabelText('Password'), {
      target: { value: 'password123' },
    });
    fireEvent.click(screen.getByRole('button', { name: /Sign in/i }));

    await waitFor(() => {
      expect(signIn).toHaveBeenCalledWith('test@example.com', 'password123');
    });
  });

  test('shows error on signIn failure', async () => {
    const signIn = jest.fn().mockRejectedValue(new Error('Invalid'));
    renderLoginPage({ ...defaultAuth, signIn });

    fireEvent.change(screen.getByLabelText('Email'), {
      target: { value: 'test@example.com' },
    });
    fireEvent.change(screen.getByLabelText('Password'), {
      target: { value: 'wrongpass' },
    });
    fireEvent.click(screen.getByRole('button', { name: /Sign in/i }));

    await waitFor(() => {
      expect(screen.getByText('Invalid email or password')).toBeInTheDocument();
    });
  });

  test('shows loading state during signIn', async () => {
    let resolveSignIn;
    const signIn = jest.fn(
      () => new Promise((resolve) => { resolveSignIn = resolve; })
    );
    renderLoginPage({ ...defaultAuth, signIn });

    fireEvent.change(screen.getByLabelText('Email'), {
      target: { value: 'test@example.com' },
    });
    fireEvent.change(screen.getByLabelText('Password'), {
      target: { value: 'password' },
    });
    fireEvent.click(screen.getByRole('button', { name: /Sign in/i }));

    await waitFor(() => {
      expect(screen.getByText('Signing in...')).toBeInTheDocument();
    });
    resolveSignIn({});
  });

  test('sends reset email in reset mode', async () => {
    renderLoginPage(defaultAuth);
    fireEvent.click(screen.getByText('Forgot password?'));
    fireEvent.change(screen.getByLabelText('Email'), {
      target: { value: 'reset@example.com' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Send Reset Link' }));

    await waitFor(() => {
      expect(supabase.auth.resetPasswordForEmail).toHaveBeenCalledWith(
        'reset@example.com',
        expect.objectContaining({ redirectTo: expect.stringContaining('/login') })
      );
    });
  });

  test('shows success message after reset email sent', async () => {
    renderLoginPage(defaultAuth);
    fireEvent.click(screen.getByText('Forgot password?'));
    fireEvent.change(screen.getByLabelText('Email'), {
      target: { value: 'reset@example.com' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Send Reset Link' }));

    await waitFor(() => {
      expect(screen.getByText(/Reset link sent! Check your email/i)).toBeInTheDocument();
    });
  });
});

import { render, screen, fireEvent, waitFor, act } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { AuthContext } from '@/contexts/AuthContext';
import { ToastProvider } from '@/components/Toast';
import SettingsPage from '@/pages/SettingsPage';

jest.mock('@/lib/supabase', () => {
  const chain = {
    __value: { data: null, count: 0, err: null },
    select: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    single: jest.fn().mockReturnThis(),
    upsert: jest.fn().mockReturnThis(),
    then: jest.fn(function (resolve) { resolve(chain.__value); }),
  };
  return {
    supabase: {
      from: jest.fn(() => chain),
      auth: {
        resetPasswordForEmail: jest.fn(),
      },
      __chain: chain,
    },
  };
});

const _mod = require('@/lib/supabase');
const supabase = _mod.supabase;
const __chain = _mod.supabase.__chain;

const mockUser = { id: 'user-1', email: 'jane@example.com' };

const mockPrefs = {
  email_notifications: true,
  push_notifications: true,
  event_reminders: true,
  job_alerts: true,
  mentorship_updates: true,
  weekly_digest: false,
};

function renderPage(authValue) {
  return render(
    <MemoryRouter>
      <AuthContext.Provider value={authValue}>
        <ToastProvider>
          <SettingsPage />
        </ToastProvider>
      </AuthContext.Provider>
    </MemoryRouter>
  );
}

const defaultAuth = {
  user: mockUser,
  profile: { first_name: 'Jane' },
  loading: false,
  isAuthenticated: true,
  role: 'alumni',
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

describe('SettingsPage', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    __chain.__value = { data: mockPrefs, err: null };
    supabase.auth.resetPasswordForEmail.mockResolvedValue({ error: null });
  });

  test('renders Settings title', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    expect(screen.getByText('Settings')).toBeInTheDocument();
  });

  test('renders Notifications tab', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    expect(screen.getByText('Notifications')).toBeInTheDocument();
  });

  test('renders Security tab', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    expect(screen.getByText('Security')).toBeInTheDocument();
  });

  test('renders notification fields after load', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Email Notifications')).toBeInTheDocument();
      expect(screen.getByText('Push Notifications')).toBeInTheDocument();
      expect(screen.getByText('Event Reminders')).toBeInTheDocument();
      expect(screen.getByText('Job Alerts')).toBeInTheDocument();
      expect(screen.getByText('Mentorship Updates')).toBeInTheDocument();
      expect(screen.getByText('Weekly Digest')).toBeInTheDocument();
    });
  });

  test('renders Save Preferences button', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Save Preferences')).toBeInTheDocument();
    });
  });

  test('switches to Security tab on click', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    fireEvent.click(screen.getByText('Security'));
    expect(screen.getByText('Email Address')).toBeInTheDocument();
    expect(screen.getByText('Password')).toBeInTheDocument();
  });

  test('shows email in security tab', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    fireEvent.click(screen.getByText('Security'));
    expect(screen.getByText('jane@example.com')).toBeInTheDocument();
  });

  test('shows Send Reset Link button in security tab', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    fireEvent.click(screen.getByText('Security'));
    expect(screen.getByText('Send Reset Link')).toBeInTheDocument();
  });

  test('opens confirm dialog on Send Reset Link click', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    fireEvent.click(screen.getByText('Security'));
    fireEvent.click(screen.getByText('Send Reset Link'));
    await waitFor(() => {
      expect(screen.getByText('Send Password Reset Link')).toBeInTheDocument();
    });
  });

  test('calls supabase upsert on save', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Save Preferences')).toBeInTheDocument();
    });
    await act(async () => {
      fireEvent.click(screen.getByText('Save Preferences'));
    });
    await waitFor(() => {
      expect(__chain.upsert).toHaveBeenCalled();
    });
  });

  test('shows success message after save', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Save Preferences')).toBeInTheDocument();
    });
    await act(async () => {
      fireEvent.click(screen.getByText('Save Preferences'));
    });
    await waitFor(() => {
      expect(screen.getAllByText('Settings saved!').length).toBeGreaterThan(0);
    });
  });

  test('rolls back on save error', async () => {
    __chain.__value = { data: null, err: { message: 'Save failed' } };
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Save Preferences')).toBeInTheDocument();
    });
    await act(async () => {
      fireEvent.click(screen.getByText('Save Preferences'));
    });
    await waitFor(() => {
      expect(screen.getByText('Save failed')).toBeInTheDocument();
    });
  });

  test('shows error on fetch failure', async () => {
    __chain.__value = {
      data: null,
      err: { message: 'Prefs error', code: 'OTHER' },
    };
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Prefs error')).toBeInTheDocument();
    });
  });

  test('uses default prefs when no existing prefs (PGRST116)', async () => {
    __chain.__value = {
      data: null,
      err: { code: 'PGRST116', message: 'Not found' },
    };
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Email Notifications')).toBeInTheDocument();
    });
  });

  test('renders notification descriptions', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Receive notifications via email')).toBeInTheDocument();
      expect(screen.getByText('Receive push notifications in browser')).toBeInTheDocument();
    });
  });
});

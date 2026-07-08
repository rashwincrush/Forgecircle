import { render, screen, act, waitFor } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';

// Mock supabase to prevent real API calls
jest.mock('@/lib/supabase', () => ({
  supabase: {
    auth: {
      getSession: jest.fn().mockResolvedValue({ data: { session: null } }),
      onAuthStateChange: jest.fn().mockReturnValue({
        data: { subscription: { unsubscribe: jest.fn() } },
      }),
      signInWithPassword: jest.fn(),
      signOut: jest.fn().mockResolvedValue({ error: null }),
      resetPasswordForEmail: jest.fn(),
    },
    from: jest.fn().mockReturnValue({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      maybeSingle: jest.fn().mockResolvedValue({ data: null, error: null }),
    }),
  },
}));

// Mock AuthContext to use test auth values instead of calling supabase
let mockAuthValue = null;
jest.mock('@/contexts/AuthContext', () => {
  const actual = jest.requireActual('react');
  const createContext = actual.createContext;
  const AuthContext = createContext(null);
  return {
    AuthContext,
    AuthProvider: ({ children }) => {
      return actual.createElement(AuthContext.Provider, { value: mockAuthValue }, children);
    },
    useAuth: () => mockAuthValue,
  };
});

// Mock BrowserRouter to pass children through (we use MemoryRouter for testing)
// react-router-dom v7 uses getters that throw, so we use getOwnPropertyDescriptor
jest.mock('react-router-dom', () => {
  const actual = jest.requireActual('react-router-dom');
  const mockModule = {};
  // Copy all properties including getters, catching any that throw
  const allProps = Object.getOwnPropertyNames(actual);
  for (const key of allProps) {
    try {
      const desc = Object.getOwnPropertyDescriptor(actual, key);
      if (desc && 'value' in desc) {
        mockModule[key] = desc.value;
      } else if (desc && desc.get) {
        try {
          mockModule[key] = desc.get.call(actual);
        } catch (e) {
          // Skip properties that throw on access (like HydratedRouter)
        }
      }
    } catch (e) {
      // Skip problematic properties
    }
  }
  // Override BrowserRouter
  mockModule.BrowserRouter = ({ children }) => children;
  return mockModule;
});

const App = require('@/App').default;

const unauthenticatedAuth = {
  user: null,
  profile: null,
  loading: false,
  isAuthenticated: false,
  role: null,
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

const authenticatedAuth = {
  user: { id: '123', email: 'test@example.com' },
  profile: { id: '123', first_name: 'Test', last_name: 'User', role: 'alumni' },
  loading: false,
  isAuthenticated: true,
  role: 'alumni',
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

function renderApp(initialPath, authValue) {
  mockAuthValue = authValue;
  return render(
    <MemoryRouter initialEntries={[initialPath]}>
      <App />
    </MemoryRouter>
  );
}

describe('App Integration (lazy imports + Suspense)', () => {
  test('renders LandingPage on / route', async () => {
    await act(async () => {
      renderApp('/', unauthenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('ForgeCircle')).toBeInTheDocument();
    });
  });

  test('renders LoginPage on /login when unauthenticated', async () => {
    await act(async () => {
      renderApp('/login', unauthenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByText(/Sign in to your alumni network/i)).toBeInTheDocument();
    });
  });

  test('redirects to /login when unauthenticated on protected route', async () => {
    await act(async () => {
      renderApp('/dashboard', unauthenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByText(/Sign in to your alumni network/i)).toBeInTheDocument();
    });
  });

  test('renders DashboardPage when authenticated on /dashboard', async () => {
    await act(async () => {
      renderApp('/dashboard', authenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByText(/Dashboard/i)).toBeInTheDocument();
    });
  });

  test('redirects to /dashboard when authenticated on /login', async () => {
    await act(async () => {
      renderApp('/login', authenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByText(/Dashboard/i)).toBeInTheDocument();
    });
  });

  test('renders DirectoryPage when authenticated on /directory', async () => {
    await act(async () => {
      renderApp('/directory', authenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: /directory/i })).toBeInTheDocument();
    });
  });

  test('renders EventsPage when authenticated on /events', async () => {
    await act(async () => {
      renderApp('/events', authenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getAllByRole('heading', { name: /events/i }).length).toBeGreaterThan(0);
    });
  });

  test('renders JobsPage when authenticated on /jobs', async () => {
    await act(async () => {
      renderApp('/jobs', authenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: /jobs/i })).toBeInTheDocument();
    });
  });

  test('renders MentorshipPage when authenticated on /mentorship', async () => {
    await act(async () => {
      renderApp('/mentorship', authenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: /find a mentor/i })).toBeInTheDocument();
    });
  });

  test('renders ProfilePage when authenticated on /profile', async () => {
    await act(async () => {
      renderApp('/profile', authenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: /profile/i })).toBeInTheDocument();
    });
  });

  test('renders SettingsPage when authenticated on /settings', async () => {
    await act(async () => {
      renderApp('/settings', authenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: /settings/i })).toBeInTheDocument();
    });
  });

  test('wildcard route redirects to /', async () => {
    await act(async () => {
      renderApp('/nonexistent', unauthenticatedAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('ForgeCircle')).toBeInTheDocument();
    });
  });
});

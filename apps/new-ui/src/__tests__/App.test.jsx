import { useContext } from 'react';
import { render, screen } from '@testing-library/react';
import { MemoryRouter, Route, Routes, Navigate } from 'react-router-dom';
import { AuthContext } from '@/contexts/AuthContext';

function ProtectedRoute({ children }) {
  const { isAuthenticated, loading } = useContext(AuthContext);
  if (loading) {
    return <div data-testid="loading">Loading...</div>;
  }
  if (!isAuthenticated) return <Navigate to="/login" replace />;
  return children;
}

function PublicRoute({ children }) {
  const { isAuthenticated, loading } = useContext(AuthContext);
  if (loading) {
    return <div data-testid="loading">Loading...</div>;
  }
  if (isAuthenticated) return <Navigate to="/dashboard" replace />;
  return children;
}

function renderWithRouter(initialPath, authValue) {
  return render(
    <AuthContext.Provider value={authValue}>
      <MemoryRouter initialEntries={[initialPath]}>
        <Routes>
          <Route path="/" element={<div data-testid="landing">Landing</div>} />
          <Route
            path="/login"
            element={
              <PublicRoute>
                <div data-testid="login">Login</div>
              </PublicRoute>
            }
          />
          <Route
            path="/dashboard"
            element={
              <ProtectedRoute>
                <div data-testid="dashboard">Dashboard</div>
              </ProtectedRoute>
            }
          />
        </Routes>
      </MemoryRouter>
    </AuthContext.Provider>
  );
}

const authenticatedAuth = {
  user: { email: 'test@example.com' },
  profile: { first_name: 'Test' },
  loading: false,
  isAuthenticated: true,
  role: 'alumni',
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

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

const loadingAuth = {
  user: null,
  profile: null,
  loading: true,
  isAuthenticated: false,
  role: null,
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

describe('Route Protection Logic', () => {
  test('ProtectedRoute renders children when authenticated', () => {
    renderWithRouter('/dashboard', authenticatedAuth);
    expect(screen.getByTestId('dashboard')).toBeInTheDocument();
  });

  test('ProtectedRoute redirects to /login when unauthenticated', () => {
    renderWithRouter('/dashboard', unauthenticatedAuth);
    expect(screen.queryByTestId('dashboard')).not.toBeInTheDocument();
  });

  test('ProtectedRoute shows loading when auth is loading', () => {
    renderWithRouter('/dashboard', loadingAuth);
    expect(screen.getByTestId('loading')).toBeInTheDocument();
  });

  test('PublicRoute renders children when unauthenticated', () => {
    renderWithRouter('/login', unauthenticatedAuth);
    expect(screen.getByTestId('login')).toBeInTheDocument();
  });

  test('PublicRoute redirects to /dashboard when authenticated', () => {
    renderWithRouter('/login', authenticatedAuth);
    expect(screen.queryByTestId('login')).not.toBeInTheDocument();
  });

  test('PublicRoute shows loading when auth is loading', () => {
    renderWithRouter('/login', loadingAuth);
    expect(screen.getByTestId('loading')).toBeInTheDocument();
  });

  test('Landing page is accessible without auth', () => {
    renderWithRouter('/', unauthenticatedAuth);
    expect(screen.getByTestId('landing')).toBeInTheDocument();
  });

  test('Landing page is accessible with auth', () => {
    renderWithRouter('/', authenticatedAuth);
    expect(screen.getByTestId('landing')).toBeInTheDocument();
  });
});

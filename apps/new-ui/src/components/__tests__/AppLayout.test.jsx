import { render, screen, fireEvent, act } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { AuthContext } from '@/contexts/AuthContext';
import AppLayout from '@/components/AppLayout';

const mockProfile = {
  id: 'user-1',
  first_name: 'Jane',
  last_name: 'Doe',
  role: 'alumni',
};

const defaultAuth = {
  user: { id: 'user-1', email: 'jane@example.com' },
  profile: mockProfile,
  loading: false,
  isAuthenticated: true,
  role: 'alumni',
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

function renderLayout(authValue = defaultAuth, initialPath = '/dashboard') {
  return render(
    <AuthContext.Provider value={authValue}>
      <MemoryRouter initialEntries={[initialPath]}>
        <AppLayout>
          <div data-testid="content">Page Content</div>
        </AppLayout>
      </MemoryRouter>
    </AuthContext.Provider>
  );
}

describe('AppLayout', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('renders ForgeCircle logo in sidebar', () => {
    renderLayout();
    const logos = screen.getAllByText('ForgeCircle');
    expect(logos.length).toBeGreaterThan(0);
  });

  test('renders all 7 navigation links', () => {
    renderLayout();
    expect(screen.getByText('Dashboard')).toBeInTheDocument();
    expect(screen.getByText('Directory')).toBeInTheDocument();
    expect(screen.getByText('Events')).toBeInTheDocument();
    expect(screen.getByText('Jobs')).toBeInTheDocument();
    expect(screen.getByText('Mentorship')).toBeInTheDocument();
    expect(screen.getByText('Profile')).toBeInTheDocument();
    expect(screen.getByText('Settings')).toBeInTheDocument();
  });

  test('renders Sign out button', () => {
    renderLayout();
    expect(screen.getByText('Sign out')).toBeInTheDocument();
  });

  test('renders user first name in sidebar', () => {
    renderLayout();
    expect(screen.getByText(/Jane/)).toBeInTheDocument();
  });

  test('renders user last name in sidebar', () => {
    renderLayout();
    expect(screen.getByText(/Doe/)).toBeInTheDocument();
  });

  test('renders user role in sidebar', () => {
    renderLayout();
    expect(screen.getByText('alumni')).toBeInTheDocument();
  });

  test('renders user initial avatar', () => {
    renderLayout();
    expect(screen.getByText('J')).toBeInTheDocument();
  });

  test('renders children content', () => {
    renderLayout();
    expect(screen.getByTestId('content')).toBeInTheDocument();
    expect(screen.getByText('Page Content')).toBeInTheDocument();
  });

  test('renders mobile header with menu button', () => {
    renderLayout();
    expect(screen.getByRole('button', { name: /open menu/i })).toBeInTheDocument();
  });

  test('calls signOut on Sign out click', async () => {
    const signOutMock = jest.fn().mockResolvedValue(undefined);
    renderLayout({ ...defaultAuth, signOut: signOutMock });
    await act(async () => {
      fireEvent.click(screen.getByText('Sign out'));
    });
    expect(signOutMock).toHaveBeenCalled();
  });

  test('shows fallback initial A when no profile first_name', () => {
    renderLayout({
      ...defaultAuth,
      profile: { ...mockProfile, first_name: null },
    });
    expect(screen.getByText('A')).toBeInTheDocument();
  });

  test('shows fallback role alumni when no profile role', () => {
    renderLayout({
      ...defaultAuth,
      profile: { ...mockProfile, role: null },
    });
    expect(screen.getByText('alumni')).toBeInTheDocument();
  });

  test('toggles mobile sidebar on menu button click', () => {
    renderLayout();
    const menuButton = screen.getByRole('button', { name: /open menu/i });
    fireEvent.click(menuButton);
    // After click, sidebar should be open (overlay appears)
    const overlay = document.querySelector('.bg-black\\/50');
    expect(overlay).toBeInTheDocument();
  });

  test('closes sidebar on overlay click', () => {
    renderLayout();
    const menuButton = screen.getByRole('button', { name: /open menu/i });
    fireEvent.click(menuButton);
    const overlay = document.querySelector('.bg-black\\/50');
    expect(overlay).toBeInTheDocument();
    fireEvent.click(overlay);
    expect(document.querySelector('.bg-black\\/50')).not.toBeInTheDocument();
  });

  test('renders all nav items as NavLink', () => {
    renderLayout();
    const navLinks = screen.getAllByRole('link');
    // 7 nav items + potentially other links
    expect(navLinks.length).toBeGreaterThanOrEqual(7);
  });
});

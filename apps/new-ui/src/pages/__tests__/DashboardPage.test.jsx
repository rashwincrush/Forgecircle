import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { AuthContext } from '@/contexts/AuthContext';
// AuthContext is exported from the module for testing purposes
import DashboardPage from '@/pages/DashboardPage';

function renderWithProviders(authValue) {
  return render(
    <MemoryRouter>
      <AuthContext.Provider value={authValue}>
        <DashboardPage />
      </AuthContext.Provider>
    </MemoryRouter>
  );
}

const defaultAuth = {
  user: { email: 'jane@example.com' },
  profile: { first_name: 'Jane', last_name: 'Doe', role: 'alumni' },
  loading: false,
  isAuthenticated: true,
  role: 'alumni',
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

describe('DashboardPage', () => {
  test('renders welcome message with profile name', () => {
    renderWithProviders(defaultAuth);
    expect(screen.getByText(/Welcome, Jane/)).toBeInTheDocument();
  });

  test('falls back to email username when no profile', () => {
    renderWithProviders({
      ...defaultAuth,
      profile: null,
    });
    expect(screen.getByText(/Welcome, jane/)).toBeInTheDocument();
  });

  test('falls back to Alumni when no user or profile', () => {
    renderWithProviders({
      ...defaultAuth,
      user: null,
      profile: null,
    });
    expect(screen.getByText(/Welcome, Alumni/)).toBeInTheDocument();
  });

  test('renders Profile stat with full name', () => {
    renderWithProviders(defaultAuth);
    expect(screen.getByText('Profile')).toBeInTheDocument();
    expect(screen.getByText('Jane Doe')).toBeInTheDocument();
  });

  test('renders Email stat', () => {
    renderWithProviders(defaultAuth);
    expect(screen.getByText('Email')).toBeInTheDocument();
    expect(screen.getByText('jane@example.com')).toBeInTheDocument();
  });

  test('renders Role stat', () => {
    renderWithProviders(defaultAuth);
    expect(screen.getByText('Role')).toBeInTheDocument();
    expect(screen.getByText('alumni')).toBeInTheDocument();
  });

  test('renders Quick Access section', () => {
    renderWithProviders(defaultAuth);
    expect(screen.getByText('Quick Access')).toBeInTheDocument();
  });

  test('renders four feature links', () => {
    renderWithProviders(defaultAuth);
    expect(screen.getByText('Directory')).toBeInTheDocument();
    expect(screen.getByText('Events')).toBeInTheDocument();
    expect(screen.getByText('Jobs')).toBeInTheDocument();
    expect(screen.getByText('Mentorship')).toBeInTheDocument();
  });

  test('feature links point to correct routes', () => {
    renderWithProviders(defaultAuth);
    const directoryLink = screen.getByText('Directory').closest('a');
    expect(directoryLink).toHaveAttribute('href', '/directory');
    const eventsLink = screen.getByText('Events').closest('a');
    expect(eventsLink).toHaveAttribute('href', '/events');
    const jobsLink = screen.getByText('Jobs').closest('a');
    expect(jobsLink).toHaveAttribute('href', '/jobs');
    const mentorshipLink = screen.getByText('Mentorship').closest('a');
    expect(mentorshipLink).toHaveAttribute('href', '/mentorship');
  });

  test('renders Explore text on each feature card', () => {
    renderWithProviders(defaultAuth);
    const exploreLinks = screen.getAllByText('Explore');
    expect(exploreLinks).toHaveLength(4);
  });

  test('renders feature descriptions', () => {
    renderWithProviders(defaultAuth);
    expect(
      screen.getByText('Search alumni by name, year, or company')
    ).toBeInTheDocument();
    expect(
      screen.getByText('Discover and register for upcoming events')
    ).toBeInTheDocument();
    expect(
      screen.getByText('Browse exclusive job postings')
    ).toBeInTheDocument();
    expect(
      screen.getByText('Find a mentor or become one')
    ).toBeInTheDocument();
  });
});

import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import LandingPage from '@/pages/LandingPage';

function renderWithRouter() {
  return render(
    <MemoryRouter>
      <LandingPage />
    </MemoryRouter>
  );
}

describe('LandingPage', () => {
  test('renders ForgeCircle title', () => {
    renderWithRouter();
    expect(screen.getByText('ForgeCircle')).toBeInTheDocument();
  });

  test('renders tagline', () => {
    renderWithRouter();
    expect(
      screen.getByText(/Connect with fellow alumni/i)
    ).toBeInTheDocument();
  });

  test('renders Sign in link', () => {
    renderWithRouter();
    expect(screen.getByText('Sign in')).toBeInTheDocument();
  });

  test('renders Learn more link', () => {
    renderWithRouter();
    expect(screen.getByText('Learn more')).toBeInTheDocument();
  });

  test('renders three feature cards', () => {
    renderWithRouter();
    expect(screen.getByText('Alumni Directory')).toBeInTheDocument();
    expect(screen.getByText('Events & RSVP')).toBeInTheDocument();
    expect(screen.getByText('Job Board')).toBeInTheDocument();
  });

  test('Sign in link points to /login', () => {
    renderWithRouter();
    const signInLink = screen.getByText('Sign in').closest('a');
    expect(signInLink).toHaveAttribute('href', '/login');
  });

  test('Learn more link is external', () => {
    renderWithRouter();
    const learnMoreLink = screen.getByText('Learn more').closest('a');
    expect(learnMoreLink).toHaveAttribute('href', 'https://forgecircle.com');
  });
});

import { render } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { toHaveNoViolations } from 'jest-axe';
import { axe } from 'jest-axe';
import LandingPage from '@/pages/LandingPage';
import EmptyState from '@/components/EmptyState';
import { CardSkeleton, ListSkeleton, Spinner } from '@/components/Skeletons';
import ErrorBoundary from '@/components/ErrorBoundary';
import ConfirmDialog from '@/components/ConfirmDialog';
import { ToastProvider } from '@/components/Toast';
import { AuthContext } from '@/contexts/AuthContext';
import AppLayout from '@/components/AppLayout';

expect.extend(toHaveNoViolations);

function renderWithRouter(ui) {
  return render(<MemoryRouter>{ui}</MemoryRouter>);
}

const mockAuth = {
  user: { id: '123', email: 'test@example.com' },
  profile: { id: '123', first_name: 'Test', last_name: 'User', role: 'alumni' },
  loading: false,
  isAuthenticated: true,
  role: 'alumni',
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

function renderWithAuth(ui) {
  return render(
    <AuthContext.Provider value={mockAuth}>
      <MemoryRouter>{ui}</MemoryRouter>
    </AuthContext.Provider>
  );
}

describe('Accessibility (jest-axe)', () => {
  test('LandingPage has no a11y violations', async () => {
    const { container } = renderWithRouter(<LandingPage />);
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  test('EmptyState has no a11y violations', async () => {
    const { container } = render(
      <EmptyState title="No results" message="Try adjusting your search" />
    );
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  test('EmptyState with action has no a11y violations', async () => {
    const { container } = render(
      <EmptyState title="No events" message="Check back later">
        <button>Refresh</button>
      </EmptyState>
    );
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  test('CardSkeleton has no a11y violations', async () => {
    const { container } = render(<CardSkeleton />);
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  test('ListSkeleton has no a11y violations', async () => {
    const { container } = render(<ListSkeleton count={3} />);
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  test('Spinner has no a11y violations', async () => {
    const { container } = render(<Spinner />);
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  test('ErrorBoundary fallback has no a11y violations', async () => {
    function ThrowComponent() {
      throw new Error('Test error');
    }
    const { container } = render(
      <ErrorBoundary>
        <ThrowComponent />
      </ErrorBoundary>
    );
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  // Phase 18: Expanded a11y tests
  test('ConfirmDialog has no a11y violations', async () => {
    const { container } = render(
      <ConfirmDialog
        open={true}
        title="Delete account?"
        message="This action cannot be undone."
        onConfirm={jest.fn()}
        onCancel={jest.fn()}
      />
    );
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  test('ConfirmDialog with loading state has no a11y violations', async () => {
    const { container } = render(
      <ConfirmDialog
        open={true}
        title="Sending..."
        message="Please wait."
        loading={true}
        onConfirm={jest.fn()}
        onCancel={jest.fn()}
      />
    );
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  test('AppLayout has no a11y violations', async () => {
    const { container } = renderWithAuth(
      <AppLayout>
        <div>Page content</div>
      </AppLayout>
    );
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });

  test('ToastProvider with no toasts has no a11y violations', async () => {
    const { container } = render(
      <ToastProvider>
        <div>Content</div>
      </ToastProvider>
    );
    const results = await axe(container);
    expect(results).toHaveNoViolations();
  });
});

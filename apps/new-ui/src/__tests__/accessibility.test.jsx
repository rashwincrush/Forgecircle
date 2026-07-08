import { render } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { toHaveNoViolations } from 'jest-axe';
import { axe } from 'jest-axe';
import LandingPage from '@/pages/LandingPage';
import EmptyState from '@/components/EmptyState';
import { CardSkeleton, ListSkeleton, Spinner } from '@/components/Skeletons';
import ErrorBoundary from '@/components/ErrorBoundary';

expect.extend(toHaveNoViolations);

function renderWithRouter(ui) {
  return render(<MemoryRouter>{ui}</MemoryRouter>);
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
});

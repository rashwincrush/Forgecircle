import { render, screen } from '@testing-library/react';
import { CardSkeleton, ListSkeleton, Spinner } from '@/components/Skeletons';

describe('CardSkeleton', () => {
  test('renders without crashing', () => {
    const { container } = render(<CardSkeleton />);
    expect(container.firstChild).toHaveClass('animate-pulse');
  });
});

describe('ListSkeleton', () => {
  test('renders default 3 items', () => {
    const { container } = render(<ListSkeleton />);
    const items = container.querySelectorAll('.animate-pulse');
    expect(items).toHaveLength(3);
  });

  test('renders custom count', () => {
    const { container } = render(<ListSkeleton count={5} />);
    const items = container.querySelectorAll('.animate-pulse');
    expect(items).toHaveLength(5);
  });

  test('renders 0 items when count is 0', () => {
    const { container } = render(<ListSkeleton count={0} />);
    const items = container.querySelectorAll('.animate-pulse');
    expect(items).toHaveLength(0);
  });
});

describe('Spinner', () => {
  test('renders with default label', () => {
    render(<Spinner />);
    expect(screen.getByText('Loading...')).toBeInTheDocument();
  });

  test('renders with custom label', () => {
    render(<Spinner label="Fetching data" />);
    expect(screen.getByText('Fetching data')).toBeInTheDocument();
  });

  test('has role=status for accessibility', () => {
    render(<Spinner label="Loading" />);
    expect(screen.getByRole('status')).toBeInTheDocument();
  });

  test('has aria-label matching label', () => {
    render(<Spinner label="Custom load" />);
    expect(screen.getByRole('status')).toHaveAttribute('aria-label', 'Custom load');
  });
});

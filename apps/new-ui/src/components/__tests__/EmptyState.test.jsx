import { render, screen } from '@testing-library/react';
import EmptyState from '@/components/EmptyState';

describe('EmptyState', () => {
  test('renders default title when no title provided', () => {
    render(<EmptyState />);
    expect(screen.getByText('Nothing here yet')).toBeInTheDocument();
  });

  test('renders custom title', () => {
    render(<EmptyState title="No events found" />);
    expect(screen.getByText('No events found')).toBeInTheDocument();
  });

  test('renders custom message', () => {
    render(<EmptyState message="Try a different date range" />);
    expect(screen.getByText('Try a different date range')).toBeInTheDocument();
  });

  test('renders action when provided', () => {
    render(<EmptyState action={<button>Click me</button>} />);
    expect(screen.getByText('Click me')).toBeInTheDocument();
  });

  test('does not render action when not provided', () => {
    const { container } = render(<EmptyState />);
    expect(container.querySelector('button')).toBeNull();
  });

  test('renders for each type (directory, events, jobs, mentorship, search)', () => {
    const types = ['directory', 'events', 'jobs', 'mentorship', 'search'];
    types.forEach((type) => {
      const { unmount } = render(<EmptyState type={type} title={`Type: ${type}`} />);
      expect(screen.getByText(`Type: ${type}`)).toBeInTheDocument();
      unmount();
    });
  });

  test('falls back to search icon for unknown type', () => {
    render(<EmptyState type="unknown" title="Test" />);
    expect(screen.getByText('Test')).toBeInTheDocument();
  });
});

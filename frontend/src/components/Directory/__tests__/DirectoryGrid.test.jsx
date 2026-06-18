import React from 'react';
import { render, screen } from '@testing-library/react';
import DirectoryGrid from '../DirectoryGrid';

jest.mock('../../../hooks/useAvatar', () => ({
  useAvatars: () => ({ avatarUrls: {}, loading: false }),
}));

jest.mock('react-router-dom', () => ({
  useNavigate: () => jest.fn(),
}));

describe('DirectoryGrid', () => {
  test('renders loading state', () => {
    render(<DirectoryGrid items={[]} loading={true} />);
    expect(screen.getByRole('status')).toBeInTheDocument();
    expect(screen.getAllByText('Loading profiles...').length).toBeGreaterThanOrEqual(1);
  });

  test('renders empty state when no items', () => {
    render(<DirectoryGrid items={[]} loading={false} />);
    expect(screen.getByText('No members found')).toBeInTheDocument();
    expect(screen.getByText(/Try adjusting your filters/i)).toBeInTheDocument();
  });

  test('renders items as cards', () => {
    const items = [
      { id: '1', full_name: 'Alice' },
      { id: '2', full_name: 'Bob' },
    ];
    render(<DirectoryGrid items={items} loading={false} />);

    expect(screen.getByText('Alice')).toBeInTheDocument();
    expect(screen.getByText('Bob')).toBeInTheDocument();
  });

  test('renders nothing when items is null/undefined', () => {
    render(<DirectoryGrid items={null} loading={false} />);
    expect(screen.getByText('No members found')).toBeInTheDocument();
  });
});

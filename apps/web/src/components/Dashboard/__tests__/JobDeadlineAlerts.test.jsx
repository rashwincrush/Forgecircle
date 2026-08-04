/**
 * JobDeadlineAlerts.test.jsx
 *
 * Tests the job deadline alerts widget:
 * - Shows loading skeleton initially
 * - Shows error state with retry when fetch fails (P0 fix verification)
 * - Returns null when no alerts (intentional design)
 * - Renders alert cards when data is loaded
 * - Error state has role="alert"
 */
import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

import JobDeadlineAlerts from '../JobDeadlineAlerts';

// Mock react-router-dom
jest.mock('react-router-dom', () => ({
  Link: ({ children, to, ...props }) => <a href={to} {...props}>{children}</a>,
}));

// Mock AuthContext
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    user: { id: 'test-user-id', email: 'alumni@forgecircle.test' },
  }),
}));

// Mock dashboard API
jest.mock('../../../api/dashboard', () => ({
  getJobDeadlineAlerts: jest.fn(),
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

const { getJobDeadlineAlerts } = require('../../../api/dashboard');

const mockAlertsData = {
  items: [
    {
      id: 'job-1',
      title: 'Frontend Developer',
      company_name: 'Tech Corp',
      location: 'Bangalore',
      hours_remaining: 20,
      urgency_level: 'urgent',
    },
    {
      id: 'job-2',
      title: 'Backend Engineer',
      company_name: 'Data Co',
      location: 'Remote',
      hours_remaining: 3,
      urgency_level: 'critical',
    },
  ],
};

describe('JobDeadlineAlerts', () => {
  beforeEach(() => {
    getJobDeadlineAlerts.mockClear();
  });

  test('shows loading skeleton initially', async () => {
    // Never resolve to keep loading state
    getJobDeadlineAlerts.mockReturnValue(new Promise(() => {}));
    render(<JobDeadlineAlerts />);
    const statusElement = screen.getByRole('status');
    expect(statusElement).toBeInTheDocument();
  });

  test('shows error state with retry when fetch fails (P0 fix verification)', async () => {
    getJobDeadlineAlerts.mockRejectedValue(new Error('Network error'));
    render(<JobDeadlineAlerts />);
    await waitFor(() => {
      expect(screen.getByText('Retry')).toBeInTheDocument();
    });
    expect(screen.getByText(/Unable to load deadline alerts right now/i)).toBeInTheDocument();
  });

  test('returns null when no alerts (intentional design)', async () => {
    getJobDeadlineAlerts.mockResolvedValue({ items: [] });
    const { container } = render(<JobDeadlineAlerts />);
    await waitFor(() => {
      // When there are no alerts, the component returns null
      // so the container should have no child elements
      expect(container.firstChild).toBeNull();
    });
  });

  test('renders alert cards when data is loaded', async () => {
    getJobDeadlineAlerts.mockResolvedValue(mockAlertsData);
    render(<JobDeadlineAlerts />);
    await waitFor(() => {
      expect(screen.getByText('Frontend Developer')).toBeInTheDocument();
      expect(screen.getByText('Backend Engineer')).toBeInTheDocument();
      expect(screen.getByText(/Closing soon/i)).toBeInTheDocument();
    });
  });

  test('error state has role="alert"', async () => {
    getJobDeadlineAlerts.mockRejectedValue(new Error('Network error'));
    render(<JobDeadlineAlerts />);
    await waitFor(() => {
      expect(screen.getByRole('alert')).toBeInTheDocument();
    });
  });
});

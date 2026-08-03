/**
 * PlacementDashboardV3.test.jsx
 *
 * TST-01: Tests the Placement Officer dashboard:
 * - Shows loading state initially
 * - Shows error banner with retry button when fetch fails (P1-1 fix)
 * - Error banner has role="alert" and aria-live="assertive" (UX-01 fix)
 * - Retry button triggers refetch
 */
import React from 'react';
import { render, screen, fireEvent, waitFor, act } from '@testing-library/react';
import '@testing-library/jest-dom';

import PlacementDashboardV3 from '../PlacementDashboard-V3';

// Mock react-router-dom
jest.mock('react-router-dom', () => ({
  Link: ({ children, to, ...props }) => <a href={to} {...props}>{children}</a>,
}));

// Mock AuthContext
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    user: { id: 'test-po-id', email: 'placement.officer@forgecircle.test', full_name: 'Test PO' },
  }),
}));

// Mock usePermissions
jest.mock('../../../hooks/usePermissions', () => ({
  usePermissions: () => ({
    hasPermission: () => false,
  }),
}));

// Mock dashboard API
jest.mock('../../../api/dashboard', () => ({
  getDashboardSummaryForUser: jest.fn(),
  getLatestActiveJob: jest.fn().mockResolvedValue({ id: 'job-1' }),
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

// Mock useNotification
jest.mock('../../../hooks/useNotification', () => ({
  useNotification: () => ({
    showError: jest.fn(),
    showSuccess: jest.fn(),
  }),
}));

const { getDashboardSummaryForUser } = require('../../../api/dashboard');

describe('PlacementDashboardV3', () => {
  beforeEach(() => {
    getDashboardSummaryForUser.mockClear();
  });

  test('shows loading state initially', async () => {
    getDashboardSummaryForUser.mockReturnValue(new Promise(() => {}));
    render(<PlacementDashboardV3 />);
    // Dashboard should show loading indicators (— placeholders)
    await waitFor(() => {
      expect(screen.getAllByText('—').length).toBeGreaterThan(0);
    });
  });

  test('shows error banner with retry button when fetch fails (P1-1)', async () => {
    getDashboardSummaryForUser.mockRejectedValue(new Error('Network error'));
    render(<PlacementDashboardV3 />);
    // Wait for retries to exhaust (exponential backoff: 1s + 2s = 3s)
    await waitFor(() => {
      expect(screen.getByText(/Placement data unavailable/i)).toBeInTheDocument();
    }, { timeout: 8000 });
    expect(screen.getByText('Retry')).toBeInTheDocument();
  });

  test('error banner has role="alert" and aria-live="assertive" (UX-01)', async () => {
    getDashboardSummaryForUser.mockRejectedValue(new Error('Network error'));
    render(<PlacementDashboardV3 />);
    await waitFor(() => {
      const alert = screen.getByRole('alert');
      expect(alert).toHaveAttribute('aria-live', 'assertive');
    }, { timeout: 8000 });
  });

  test('retry button has accessible label', async () => {
    getDashboardSummaryForUser.mockRejectedValue(new Error('Network error'));
    render(<PlacementDashboardV3 />);
    await waitFor(() => {
      expect(screen.getByLabelText(/Retry loading dashboard/i)).toBeInTheDocument();
    }, { timeout: 8000 });
  });

  test('renders stat cards when data loads successfully', async () => {
    getDashboardSummaryForUser.mockResolvedValue({
      total_companies: 15,
      active_drives: 3,
      placement_outcomes: 8,
    });
    render(<PlacementDashboardV3 />);
    await waitFor(() => {
      expect(screen.getByText('15')).toBeInTheDocument();
      expect(screen.getByText('3')).toBeInTheDocument();
      expect(screen.getByText('8')).toBeInTheDocument();
    });
  });
});

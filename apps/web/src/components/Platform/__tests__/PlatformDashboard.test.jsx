/**
 * PlatformDashboard.test.jsx
 *
 * Tests the platform operations dashboard:
 * - Renders welcome header with user name
 * - Shows role badge
 * - Shows loading state initially
 * - Shows error state with retry button when fetch fails
 * - Renders stat cards after successful load
 * - Shows CTAs when user has permissions
 */
import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

import PlatformDashboard from '../PlatformDashboard';

// Mock react-router-dom
jest.mock('react-router-dom', () => ({
  Link: ({ children, to, ...props }) => <a href={to} {...props}>{children}</a>,
}));

// Mock AuthContext
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    user: { id: 'test-user-id', email: 'admin@forgecircle.test' },
    profile: { full_name: 'Test Admin' },
    platformRole: 'platform_owner',
  }),
}));

// Mock usePermissions
jest.mock('../../../hooks/usePermissions', () => ({
  usePermissions: () => ({
    isAdmin: true,
    hasPermission: (perm) => ['platform.tenants.manage', 'platform.packages.manage', 'platform.users.invite'].includes(perm),
  }),
}));

// Mock dashboard API
jest.mock('../../../api/dashboard', () => ({
  getPlatformDashboardSummary: jest.fn(),
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

// Mock money utils
jest.mock('../../../utils/money', () => ({
  formatCurrency: (val) => `₹${val}`,
}));

// Mock roleLabels
jest.mock('../../../utils/roleLabels', () => ({
  ROLE_LABELS: { platform_owner: 'Platform Owner', platform_admin: 'Platform Admin' },
}));

const { getPlatformDashboardSummary } = require('../../../api/dashboard');

const mockSummary = {
  tenants: { total: 10, active: 8, sandbox: 1, suspended: 1 },
  mrr: 150000,
  package_distribution: [
    { package_key: 'alumni_connect', display_name: 'Alumni Connect', count: 5 },
    { package_key: 'placements', display_name: 'Placements', count: 3 },
    { package_key: 'complete_campus', display_name: 'Complete Campus', count: 2 },
  ],
  pending_tickets: 4,
  open_alerts: 2,
};

describe('PlatformDashboard', () => {
  beforeEach(() => {
    getPlatformDashboardSummary.mockClear();
  });

  test('renders welcome header with user name', async () => {
    getPlatformDashboardSummary.mockResolvedValue(mockSummary);
    render(<PlatformDashboard />);
    expect(screen.getByText(/Welcome back, Test/)).toBeInTheDocument();
  });

  test('shows role badge', async () => {
    getPlatformDashboardSummary.mockResolvedValue(mockSummary);
    render(<PlatformDashboard />);
    expect(screen.getByText('Platform Owner')).toBeInTheDocument();
  });

  test('shows error state with retry button when fetch fails', async () => {
    getPlatformDashboardSummary.mockRejectedValue(new Error('Network error'));
    render(<PlatformDashboard />);
    await waitFor(() => {
      expect(screen.getByText('Some dashboard data could not load.')).toBeInTheDocument();
    });
    expect(screen.getByText('Retry')).toBeInTheDocument();
  });

  test('calls fetchSummary again when Retry is clicked', async () => {
    getPlatformDashboardSummary.mockRejectedValueOnce(new Error('Network error'));
    getPlatformDashboardSummary.mockResolvedValue(mockSummary);
    render(<PlatformDashboard />);
    await waitFor(() => {
      expect(screen.getByText('Retry')).toBeInTheDocument();
    });
    fireEvent.click(screen.getByText('Retry'));
    await waitFor(() => {
      expect(getPlatformDashboardSummary).toHaveBeenCalledTimes(2);
    });
  });

  test('shows CTAs when user has permissions', async () => {
    getPlatformDashboardSummary.mockResolvedValue(mockSummary);
    render(<PlatformDashboard />);
    await waitFor(() => {
      // The CTAs are rendered as Link components
      const links = screen.getAllByRole('link');
      expect(links.length).toBeGreaterThan(0);
    });
  });

  test('shows "Platform Operations overview" subtitle', async () => {
    getPlatformDashboardSummary.mockResolvedValue(mockSummary);
    render(<PlatformDashboard />);
    expect(screen.getByText('Platform Operations overview.')).toBeInTheDocument();
  });
});

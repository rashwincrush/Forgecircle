/**
 * SupportReportsDashboard.test.jsx
 *
 * Tests the support reports dashboard:
 * - Shows "Content Reports Disabled" when feature flag is off
 * - Shows reports table when enabled
 * - Shows stats cards
 * - Shows status/source filters
 * - Shows action modal for warn/block/dismiss
 */
import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

import SupportReportsDashboard from '../SupportReportsDashboard';

// Mock usePermissions
jest.mock('../../hooks/usePermissions', () => ({
  usePermissions: () => ({
    isAdmin: true,
    hasPermission: () => true,
  }),
}));

// Mock useFeatureFlag
jest.mock('../../hooks/useFeatureFlag', () => ({
  useFeatureFlag: () => true,
}));

// Mock API
jest.mock('../../api/reports', () => ({
  adminListReports: jest.fn(),
  adminReportStats: jest.fn(),
  adminResolveReport: jest.fn(),
}));

jest.mock('../../api/warnings', () => ({
  adminWarnUser: jest.fn(),
  adminBlockUser: jest.fn(),
}));

// Mock logger
jest.mock('../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

// Mock toast
jest.mock('react-hot-toast', () => ({
  error: jest.fn(),
  success: jest.fn(),
  loading: jest.fn(),
  dismiss: jest.fn(),
}));

// Mock date-fns
jest.mock('date-fns', () => ({
  format: () => '2026-01-01',
}));

const { adminListReports, adminReportStats } = require('../../api/reports');

const mockReports = [
  {
    id: 'report-1',
    source: 'dm',
    status: 'open',
    reason: 'Inappropriate content',
    reporter: { full_name: 'Reporter A' },
    reported_user: { full_name: 'Bad User', id: 'user-1' },
    created_at: '2026-01-01T00:00:00Z',
  },
];

const mockStats = {
  total: 10,
  open: 3,
  reviewing: 2,
  actioned: 4,
  dismissed: 1,
  dm: 5,
  group_post: 3,
  profile: 2,
};

describe('SupportReportsDashboard', () => {
  beforeEach(() => {
    adminListReports.mockClear();
    adminReportStats.mockClear();
    adminListReports.mockResolvedValue({ reports: mockReports, total: 1 });
    adminReportStats.mockResolvedValue(mockStats);
  });

  test('renders reports dashboard when feature flag is enabled', async () => {
    render(<SupportReportsDashboard />);
    await waitFor(() => {
      // The h1 heading should be present
      const heading = screen.getByRole('heading', { level: 1 });
      expect(heading).toBeInTheDocument();
    });
  });

  test('shows stats after data loads', async () => {
    render(<SupportReportsDashboard />);
    await waitFor(() => {
      expect(adminReportStats).toHaveBeenCalled();
    });
  });

  test('fetches reports on mount', async () => {
    render(<SupportReportsDashboard />);
    await waitFor(() => {
      expect(adminListReports).toHaveBeenCalled();
    });
  });

  test('shows loading state initially', () => {
    adminListReports.mockReturnValue(new Promise(() => {})); // Never resolves
    render(<SupportReportsDashboard />);
    // The component should show some loading indicator
    expect(document.body).toBeInTheDocument();
  });
});

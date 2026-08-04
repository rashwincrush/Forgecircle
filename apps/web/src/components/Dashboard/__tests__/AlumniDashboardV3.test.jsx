/**
 * AlumniDashboardV3.test.jsx
 *
 * Tests the alumni dashboard (V3):
 * - Renders welcome header with user name
 * - Shows error banner with retry button when summary fetch fails
 * - Renders stat cards after successful load
 * - Does not crash when relationships is null (P0 fix verification)
 * - Error banner has role="alert" and aria-live="assertive"
 */
import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

import AlumniDashboardV3 from '../AlumniDashboard-V3';

// Mock react-router-dom
jest.mock('react-router-dom', () => ({
  Link: ({ children, to, ...props }) => <a href={to} {...props}>{children}</a>,
  useNavigate: () => jest.fn(() => {}),
}));

// Mock react-i18next
jest.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (key, options) => {
      if (key === 'dashboard.welcomeBack' && options?.name) {
        return `Welcome back, ${options.name}`;
      }
      return key;
    },
  }),
}));

// Mock AuthContext
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    user: { id: 'test-user-id', email: 'alumni@forgecircle.test' },
    profile: { full_name: 'Test Alumni' },
  }),
}));

// Mock useMentorshipSummary hook
jest.mock('../../../hooks/useMentorshipSummary', () => ({
  useMentorshipSummary: jest.fn(() => ({
    loading: false,
    error: null,
    requests: [],
    relationships: [],
    mentorRow: null,
    refetch: jest.fn(),
  })),
}));

// Mock useRoleCounts hook
jest.mock('../../../hooks/useRoleCounts', () => ({
  useRoleCounts: jest.fn(() => ({
    loading: false,
    error: null,
    counts: {},
  })),
}));

// Mock dashboard API
jest.mock('../../../api/dashboard', () => ({
  getDashboardSummaryForUser: jest.fn(),
  getCareerTrajectoryJobs: jest.fn(),
  getProfileCompletenessScore: jest.fn(),
  getJobDeadlineAlerts: jest.fn(),
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

// Mock react-hot-toast
jest.mock('react-hot-toast', () => ({
  toast: { error: jest.fn(), success: jest.fn() },
}));

// Mock ErrorBoundary component
jest.mock('../../shared/ErrorBoundary', () => ({
  ErrorBoundary: ({ children }) => <>{children}</>,
}));

// Mock all child widget components as simple stubs
jest.mock('../ProfileCompletenessCard', () => {
  return function ProfileCompletenessCardStub() {
    return <div data-testid="profile-completeness-card">Profile Strength</div>;
  };
});

jest.mock('../AlumniAtCompanyCard', () => {
  return function AlumniAtCompanyCardStub() {
    return <div data-testid="alumni-at-company-card">Alumni at Company</div>;
  };
});

jest.mock('../PeopleYouMayKnowCard', () => {
  return function PeopleYouMayKnowCardStub() {
    return <div data-testid="people-you-may-know-card">People You May Know</div>;
  };
});

jest.mock('../CareerTrajectoryJobs', () => {
  return function CareerTrajectoryJobsStub() {
    return <div data-testid="career-trajectory-jobs">Career Trajectory</div>;
  };
});

jest.mock('../JobDeadlineAlerts', () => {
  return function JobDeadlineAlertsStub() {
    return <div data-testid="job-deadline-alerts">Job Deadline Alerts</div>;
  };
});

jest.mock('../NewsWidget', () => {
  return function NewsWidgetStub() {
    return <div data-testid="news-widget">News</div>;
  };
});

const { getDashboardSummaryForUser } = require('../../../api/dashboard');
const { useMentorshipSummary } = require('../../../hooks/useMentorshipSummary');

const mockSummary = {
  counts: { total_alumni: 100, active_jobs: 25 },
  upcoming_events_list: [],
  recommended_jobs_list: [],
};

describe('AlumniDashboardV3', () => {
  beforeEach(() => {
    getDashboardSummaryForUser.mockClear();
    useMentorshipSummary.mockClear();
    // Reset to default mock implementation
    useMentorshipSummary.mockReturnValue({
      loading: false,
      error: null,
      requests: [],
      relationships: [],
      mentorRow: null,
      refetch: jest.fn(),
    });
  });

  test('renders welcome header with user name', async () => {
    getDashboardSummaryForUser.mockResolvedValue(mockSummary);
    render(<AlumniDashboardV3 />);
    expect(screen.getByText(/Welcome back, Test/)).toBeInTheDocument();
  });

  test('shows error banner with retry button when summary fetch fails', async () => {
    getDashboardSummaryForUser.mockRejectedValue(new Error('Network error'));
    render(<AlumniDashboardV3 />);
    await waitFor(() => {
      expect(screen.getByText('Retry')).toBeInTheDocument();
    });
  });

  test('renders stat cards after successful load', async () => {
    getDashboardSummaryForUser.mockResolvedValue(mockSummary);
    render(<AlumniDashboardV3 />);
    await waitFor(() => {
      const statCards = document.querySelectorAll('.v3-stat-card');
      expect(statCards.length).toBeGreaterThan(0);
    });
  });

  test('does not crash when relationships is null (P0 fix verification)', async () => {
    // Mock useMentorshipSummary to return relationships: null
    useMentorshipSummary.mockReturnValue({
      loading: false,
      error: null,
      requests: [],
      relationships: null,
      mentorRow: null,
      refetch: jest.fn(),
    });
    getDashboardSummaryForUser.mockResolvedValue(mockSummary);

    // Should render without throwing
    expect(() => render(<AlumniDashboardV3 />)).not.toThrow();
    expect(screen.getByText(/Welcome back, Test/)).toBeInTheDocument();
  });

  test('error banner has role="alert" and aria-live="assertive"', async () => {
    getDashboardSummaryForUser.mockRejectedValue(new Error('Network error'));
    render(<AlumniDashboardV3 />);
    await waitFor(() => {
      const alertElements = screen.getAllByRole('alert');
      expect(alertElements.length).toBeGreaterThan(0);
      // At least one alert element should have aria-live="assertive"
      const assertiveAlert = alertElements.find(
        (el) => el.getAttribute('aria-live') === 'assertive'
      );
      expect(assertiveAlert).toBeDefined();
    });
  });
});

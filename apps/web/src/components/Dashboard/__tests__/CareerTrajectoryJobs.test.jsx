/**
 * CareerTrajectoryJobs.test.jsx
 *
 * Tests the career trajectory jobs widget:
 * - Shows loading skeleton initially
 * - Shows error state with retry button when fetch fails (P0 fix verification)
 * - Shows empty state when no jobs match (P0 fix verification — was returning null)
 * - Renders job cards when data is loaded
 * - Error state has role="alert"
 */
import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

import CareerTrajectoryJobs from '../CareerTrajectoryJobs';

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
  getCareerTrajectoryJobs: jest.fn(),
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

// Mock MatchScoreRing
jest.mock('../MatchScoreRing', () => {
  return function MatchScoreRingStub({ score }) {
    return <div data-testid="match-score-ring">{score}</div>;
  };
});

// Mock MatchBadge
jest.mock('../MatchBadge', () => {
  return function MatchBadgeStub({ reason }) {
    return <div data-testid="match-badge">{reason}</div>;
  };
});

const { getCareerTrajectoryJobs } = require('../../../api/dashboard');

const mockJobsData = {
  items: [
    {
      id: 'job-1',
      title: 'Senior Software Engineer',
      company_name: 'Tech Corp',
      location: 'Bangalore',
      experience_level: 'Senior',
      trajectory_score: 8.5,
      match_reasons: ['React', 'Node.js'],
    },
    {
      id: 'job-2',
      title: 'Product Manager',
      company_name: 'Product Co',
      location: 'Remote',
      experience_level: 'Mid',
      trajectory_score: 7.2,
      match_reasons: ['Leadership'],
    },
  ],
};

describe('CareerTrajectoryJobs', () => {
  beforeEach(() => {
    getCareerTrajectoryJobs.mockClear();
  });

  test('shows loading skeleton initially', async () => {
    // Never resolve to keep loading state
    getCareerTrajectoryJobs.mockReturnValue(new Promise(() => {}));
    render(<CareerTrajectoryJobs />);
    const statusElement = screen.getByRole('status');
    expect(statusElement).toBeInTheDocument();
  });

  test('shows error state with retry button when fetch fails (P0 fix verification)', async () => {
    getCareerTrajectoryJobs.mockRejectedValue(new Error('Network error'));
    render(<CareerTrajectoryJobs />);
    await waitFor(() => {
      expect(screen.getByText('Retry')).toBeInTheDocument();
    });
    expect(screen.getByText(/Unable to load career recommendations/i)).toBeInTheDocument();
  });

  test('shows empty state when no jobs match (P0 fix verification — was returning null)', async () => {
    getCareerTrajectoryJobs.mockResolvedValue({ items: [] });
    render(<CareerTrajectoryJobs />);
    await waitFor(() => {
      expect(
        screen.getByText(/Add more skills and experience to your profile/i)
      ).toBeInTheDocument();
    });
  });

  test('renders job cards when data is loaded', async () => {
    getCareerTrajectoryJobs.mockResolvedValue(mockJobsData);
    render(<CareerTrajectoryJobs />);
    await waitFor(() => {
      expect(screen.getByText('Senior Software Engineer')).toBeInTheDocument();
      expect(screen.getByText('Product Manager')).toBeInTheDocument();
    });
  });

  test('error state has role="alert"', async () => {
    getCareerTrajectoryJobs.mockRejectedValue(new Error('Network error'));
    render(<CareerTrajectoryJobs />);
    await waitFor(() => {
      expect(screen.getByRole('alert')).toBeInTheDocument();
    });
  });
});

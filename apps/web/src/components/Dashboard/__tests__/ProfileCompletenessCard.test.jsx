/**
 * ProfileCompletenessCard.test.jsx
 *
 * Tests the profile completeness score widget:
 * - Shows loading skeleton initially
 * - Shows error state with retry button when fetch fails (P0 fix verification — was returning null silently)
 * - Renders score ring when data is loaded
 * - Shows suggestions when available
 * - Error state has role="alert"
 */
import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

import ProfileCompletenessCard from '../ProfileCompletenessCard';

// Mock react-router-dom (not directly used but kept for consistency)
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
  getProfileCompletenessScore: jest.fn(),
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

const { getProfileCompletenessScore } = require('../../../api/dashboard');

const mockScoreData = {
  score: 72,
  suggestions: [
    { field: 'experience', label: 'Add work experience', points: 15 },
    { field: 'skills', label: 'Add more skills', points: 8 },
    { field: 'education', label: 'Add education details', points: 5 },
  ],
};

describe('ProfileCompletenessCard', () => {
  beforeEach(() => {
    getProfileCompletenessScore.mockClear();
  });

  test('shows loading skeleton initially', async () => {
    // Never resolve to keep loading state
    getProfileCompletenessScore.mockReturnValue(new Promise(() => {}));
    render(<ProfileCompletenessCard />);
    const statusElement = screen.getByRole('status');
    expect(statusElement).toBeInTheDocument();
  });

  test('shows error state with retry button when fetch fails (P0 fix verification — was returning null silently)', async () => {
    getProfileCompletenessScore.mockRejectedValue(new Error('Network error'));
    render(<ProfileCompletenessCard />);
    await waitFor(() => {
      expect(screen.getByText('Retry')).toBeInTheDocument();
    });
    expect(screen.getByText(/Unable to load profile score right now/i)).toBeInTheDocument();
  });

  test('renders score ring when data is loaded', async () => {
    getProfileCompletenessScore.mockResolvedValue(mockScoreData);
    render(<ProfileCompletenessCard />);
    await waitFor(() => {
      expect(screen.getByText('72')).toBeInTheDocument();
      expect(screen.getByText('Profile Strength')).toBeInTheDocument();
      expect(screen.getByText('Strong')).toBeInTheDocument();
    });
  });

  test('shows suggestions when available', async () => {
    getProfileCompletenessScore.mockResolvedValue(mockScoreData);
    render(<ProfileCompletenessCard />);
    await waitFor(() => {
      expect(screen.getByText(/Boost your profile/i)).toBeInTheDocument();
    });
    // Expand suggestions
    fireEvent.click(screen.getByText(/Boost your profile/i));
    expect(screen.getByText('Add work experience')).toBeInTheDocument();
    expect(screen.getByText('Add more skills')).toBeInTheDocument();
  });

  test('error state has role="alert"', async () => {
    getProfileCompletenessScore.mockRejectedValue(new Error('Network error'));
    render(<ProfileCompletenessCard />);
    await waitFor(() => {
      expect(screen.getByRole('alert')).toBeInTheDocument();
    });
  });
});

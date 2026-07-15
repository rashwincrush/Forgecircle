/**
 * @fileoverview Unit tests for SavedJobsPage component
 * Covers: rendering, empty state, loading state, error state, bookmark removal,
 *         closed/expired job badge, feature flag gating
 * Personas: @QAEngineer + @FrontendEngineer
 */

import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';

// Mock react-router-dom
jest.mock('react-router-dom', () => ({
  Link: ({ children, to }) => <a href={to}>{children}</a>,
}));

// Mock AuthContext
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({ user: { id: 'user-123' } }),
}));

// Mock useFeatureFlag — default to true
const mockUseFeatureFlag = jest.fn(() => true);
jest.mock('../../../hooks/useFeatureFlag', () => ({
  useFeatureFlag: (...args) => mockUseFeatureFlag(...args),
}));

// Mock supabase — use a function that returns the mock so it's available at call time
const mockSupabaseFrom = jest.fn();
jest.mock('../../../utils/supabase', () => ({
  supabase: {
    from: (...args) => mockSupabaseFrom(...args),
  },
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn() },
}));

// Mock bookmarks utility
const mockToggleBookmarkRPC = jest.fn();
jest.mock('../../../utils/bookmarks', () => ({
  toggleBookmarkRPC: (...args) => mockToggleBookmarkRPC(...args),
}));

// Mock LoadingSpinner
jest.mock('../../common/LoadingSpinner', () => () => (
  <div data-testid="loading-spinner">Loading...</div>
));

// Mock BookmarkButton
jest.mock('../BookmarkButton', () => ({ jobId, isBookmarked, handleBookmark }) => (
  <button
    data-testid="bookmark-btn"
    onClick={() => handleBookmark(jobId)}
    aria-label={isBookmarked ? 'Remove bookmark' : 'Add bookmark'}
  >
    Bookmark
  </button>
));

// Import after mocks are set up — use require to avoid import/first lint error
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { default: SavedJobsPage } = require('../SavedJobsPage');

const mockBookmarks = [
  { job_id: 'job-1', created_at: '2026-07-01T10:00:00Z' },
  { job_id: 'job-2', created_at: '2026-07-02T10:00:00Z' },
];

const mockJobs = [
  {
    id: 'job-1',
    title: 'Software Engineer',
    company_name: 'Acme Corp',
    location: 'Remote',
    is_active: true,
    is_approved: true,
    is_rejected: false,
    status: 'active',
  },
  {
    id: 'job-2',
    title: 'Product Manager',
    company_name: 'Tech Inc',
    location: 'Bangalore',
    is_active: false,
    is_approved: true,
    is_rejected: false,
    status: 'closed',
  },
];

function setupSupabaseMock(bookmarksData, bookmarksError, jobsData, jobsError) {
  const bookmarkQuery = {
    select: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    order: jest.fn().mockResolvedValue({ data: bookmarksData, error: bookmarksError }),
  };
  const jobQuery = {
    select: jest.fn().mockReturnThis(),
    in: jest.fn().mockReturnThis(),
    order: jest.fn().mockResolvedValue({ data: jobsData, error: jobsError }),
  };
  mockSupabaseFrom.mockImplementation((table) => (table === 'job_bookmarks' ? bookmarkQuery : jobQuery));
}

describe('SavedJobsPage', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockUseFeatureFlag.mockReturnValue(true);
  });

  test('renders loading spinner initially', async () => {
    setupSupabaseMock([], null, [], null);

    render(<SavedJobsPage />);

    expect(screen.getByTestId('loading-spinner')).toBeInTheDocument();
  });

  test('renders empty state when no bookmarks', async () => {
    setupSupabaseMock([], null, [], null);

    render(<SavedJobsPage />);

    await waitFor(() => {
      expect(screen.getByText("You haven't saved any jobs yet.")).toBeInTheDocument();
    });
    expect(screen.getByText('Browse Jobs')).toBeInTheDocument();
  });

  test('renders saved jobs list with job titles', async () => {
    setupSupabaseMock(mockBookmarks, null, mockJobs, null);

    render(<SavedJobsPage />);

    await waitFor(() => {
      expect(screen.getByText('Software Engineer')).toBeInTheDocument();
    });
    await waitFor(() => {
      expect(screen.getByText('Product Manager')).toBeInTheDocument();
    });
  });

  test('shows company name and location for saved jobs', async () => {
    setupSupabaseMock(mockBookmarks, null, mockJobs, null);

    render(<SavedJobsPage />);

    await waitFor(() => {
      expect(screen.getByText('Acme Corp')).toBeInTheDocument();
    });
    await waitFor(() => {
      expect(screen.getByText('Tech Inc')).toBeInTheDocument();
    });
    await waitFor(() => {
      expect(screen.getByText('Remote')).toBeInTheDocument();
    });
    await waitFor(() => {
      expect(screen.getByText('Bangalore')).toBeInTheDocument();
    });
  });

  test('shows "No longer accepting applications" badge for closed jobs', async () => {
    setupSupabaseMock(mockBookmarks, null, mockJobs, null);

    render(<SavedJobsPage />);

    await waitFor(() => {
      expect(screen.getByText('No longer accepting applications')).toBeInTheDocument();
    });
  });

  test('shows error message when fetch fails', async () => {
    setupSupabaseMock(null, { message: 'Database error' }, null, null);

    render(<SavedJobsPage />);

    await waitFor(() => {
      expect(screen.getByText('Failed to load your saved jobs.')).toBeInTheDocument();
    });
  });

  test('removes job from list when bookmark is toggled (unsave)', async () => {
    setupSupabaseMock(mockBookmarks, null, mockJobs, null);
    mockToggleBookmarkRPC.mockResolvedValue(false); // unbookmarked

    render(<SavedJobsPage />);

    await waitFor(() => {
      expect(screen.getByText('Software Engineer')).toBeInTheDocument();
    });

    // Click the bookmark button for the first job
    const bookmarkBtns = screen.getAllByTestId('bookmark-btn');
    fireEvent.click(bookmarkBtns[0]);

    // The job should be removed from the list
    await waitFor(() => {
      expect(screen.queryByText('Software Engineer')).not.toBeInTheDocument();
    });
  });

  test('shows feature unavailable message when jobs_enabled is false', async () => {
    mockUseFeatureFlag.mockReturnValue(false);

    render(<SavedJobsPage />);

    expect(screen.getByText('Jobs feature is not available on your current plan.')).toBeInTheDocument();
  });

  test('renders "Saved Jobs" heading', async () => {
    setupSupabaseMock([], null, [], null);

    render(<SavedJobsPage />);

    await waitFor(() => {
      expect(screen.getByRole('heading', { name: 'Saved Jobs' })).toBeInTheDocument();
    });
  });

  test('shows "Saved on" date for bookmarked jobs', async () => {
    setupSupabaseMock(mockBookmarks, null, mockJobs, null);

    render(<SavedJobsPage />);

    await waitFor(() => {
      const savedOnElements = screen.getAllByText(/Saved on/);
      expect(savedOnElements.length).toBeGreaterThanOrEqual(1);
    });
  });

  test('handles job fetch error gracefully after bookmarks are loaded', async () => {
    setupSupabaseMock(mockBookmarks, null, null, { message: 'Jobs query failed' });

    render(<SavedJobsPage />);

    await waitFor(() => {
      expect(screen.getByText('Failed to load your saved jobs.')).toBeInTheDocument();
    });
  });
});

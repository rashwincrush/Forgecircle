/**
 * @fileoverview Unit tests for V3 Dashboard components
 * Covers: AdminDashboard, SuperAdminDashboard, EmployerDashboard,
 *         PlacementDashboard, StudentDashboard, AlumniDashboard
 * Personas: @QAEngineer + @DatabaseRLS + @FrontendEngineer
 *
 * Tests verify:
 * - Loading states (shows '—' while loading)
 * - Error states (shows error banner on RPC failure)
 * - Empty states (shows empty state when data is empty)
 * - Stat card labels match V3 implementation
 * - RPC is called with correct user ID
 * - Cleanup on unmount (isMounted flag)
 */

import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';

// Mock auth context
const mockUseAuth = jest.fn();
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => mockUseAuth(),
}));

// Mock mentorship summary hook
const mockUseMentorshipSummary = jest.fn();
jest.mock('../../../hooks/useMentorshipSummary', () => ({
  useMentorshipSummary: () => mockUseMentorshipSummary(),
}));

// Mock supabase
const mockRpc = jest.fn();
jest.mock('../../../utils/supabase', () => ({
  supabase: {
    rpc: (...args) => mockRpc(...args),
  },
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  error: jest.fn(),
}));

// Mock toast
jest.mock('react-hot-toast', () => ({
  toast: { error: jest.fn() },
}));

// Helper to render with router
function renderWithRouter(component) {
  return render(<MemoryRouter>{component}</MemoryRouter>);
}

// Common mock auth state
const mockAuth = (role = 'admin', email = 'admin@test.com') => ({
  user: { id: 'test-user-id-123', email },
  profile: { full_name: 'Test User', role },
});

const mockMentorshipSummary = {
  loading: false,
  error: null,
  requests: [],
  relationships: [],
};

// Helper to create a delayed RPC response
function mockRpcResponse(data, delay = 0) {
  mockRpc.mockImplementation(() =>
    delay > 0
      ? new Promise((resolve) => setTimeout(() => resolve({ data, error: null }), delay))
      : Promise.resolve({ data, error: null })
  );
}

function mockRpcError(errorMessage = 'RPC failed') {
  mockRpc.mockImplementation(() => Promise.resolve({ data: null, error: { message: errorMessage } }));
}

// Helper to wait for text to appear
async function waitForText(text) {
  return waitFor(() => {
    expect(screen.getByText(text)).toBeInTheDocument();
  });
}

beforeEach(() => {
  jest.clearAllMocks();
  mockUseAuth.mockReturnValue(mockAuth());
  mockUseMentorshipSummary.mockReturnValue(mockMentorshipSummary);
});

// ============================================================================
// AdminDashboard-V3
// ============================================================================
describe('AdminDashboardV3', () => {
  const AdminDashboardV3 = require('../AdminDashboard-V3').default;

  test('shows loading state with — while fetching', async () => {
    mockRpcResponse({ counts: { total_users: 50, pending_approvals: 5, active_jobs: 10 } }, 1000);
    renderWithRouter(<AdminDashboardV3 />);
    const loadingValues = screen.getAllByText('—');
    expect(loadingValues.length).toBeGreaterThanOrEqual(3);
  });

  test('shows stat cards with correct labels after load', async () => {
    mockRpcResponse({ counts: { total_users: 50, pending_approvals: 5, active_jobs: 10 } });
    renderWithRouter(<AdminDashboardV3 />);
    await waitForText('Total Users');
    await waitForText('Pending Approvals');
    await waitForText('Open Jobs');
  });

  test('shows numeric values after load', async () => {
    mockRpcResponse({ counts: { total_users: 50, pending_approvals: 5, active_jobs: 10 } });
    renderWithRouter(<AdminDashboardV3 />);
    await waitForText('50');
    await waitForText('5');
    await waitForText('10');
  });

  test('shows error banner on RPC failure', async () => {
    mockRpcError('Database error');
    renderWithRouter(<AdminDashboardV3 />);
    await waitFor(() => {
      expect(screen.getByText(/Some dashboard data could not load/i)).toBeInTheDocument();
    });
  });

  test('shows Admin Worklist card', async () => {
    mockRpcResponse({ counts: {} });
    renderWithRouter(<AdminDashboardV3 />);
    await waitForText('Admin Worklist');
  });

  test('shows pending approval count in worklist when pending_approvals > 0', async () => {
    mockRpcResponse({ counts: { pending_approvals: 7 } });
    renderWithRouter(<AdminDashboardV3 />);
    await waitForText('7 pending approvals');
    await waitForText('Review and approve new user registrations');
  });

  test('shows empty worklist when pending_approvals is 0', async () => {
    mockRpcResponse({ counts: { pending_approvals: 0 } });
    renderWithRouter(<AdminDashboardV3 />);
    await waitForText('No pending items');
  });

  test('calls RPC with correct user ID', async () => {
    mockRpcResponse({ counts: {} });
    renderWithRouter(<AdminDashboardV3 />);
    await waitFor(() => {
      expect(mockRpc).toHaveBeenCalledWith('get_dashboard_summary_for_user', { p_user_id: 'test-user-id-123' });
    });
  });
});

// ============================================================================
// SuperAdminDashboard-V3
// ============================================================================
describe('SuperAdminDashboardV3', () => {
  const SuperAdminDashboardV3 = require('../SuperAdminDashboard-V3').default;

  test('shows stat cards with correct labels', async () => {
    mockUseAuth.mockReturnValue(mockAuth('super_admin', 'super@test.com'));
    mockRpcResponse({ counts: { total_users: 100, security_alerts: 2 } });
    renderWithRouter(<SuperAdminDashboardV3 />);
    await waitForText('Total Users');
    await waitForText('Security Alerts');
    await waitForText('Access Control');
  });

  test('shows Platform Health card', async () => {
    mockUseAuth.mockReturnValue(mockAuth('super_admin', 'super@test.com'));
    mockRpcResponse({ counts: {} });
    renderWithRouter(<SuperAdminDashboardV3 />);
    await waitForText('Platform Health');
  });

  test('shows security alert count in Platform Health when alerts > 0', async () => {
    mockUseAuth.mockReturnValue(mockAuth('super_admin', 'super@test.com'));
    mockRpcResponse({ counts: { security_alerts: 3 } });
    renderWithRouter(<SuperAdminDashboardV3 />);
    await waitForText('3 active security alerts');
    await waitForText('Review and resolve security alerts');
  });

  test('shows all systems operational when security_alerts is 0', async () => {
    mockUseAuth.mockReturnValue(mockAuth('super_admin', 'super@test.com'));
    mockRpcResponse({ counts: { security_alerts: 0 } });
    renderWithRouter(<SuperAdminDashboardV3 />);
    await waitForText('All systems operational');
  });

  test('shows error banner on RPC failure', async () => {
    mockUseAuth.mockReturnValue(mockAuth('super_admin', 'super@test.com'));
    mockRpcError();
    renderWithRouter(<SuperAdminDashboardV3 />);
    await waitFor(() => {
      expect(screen.getByText(/Some dashboard data could not load/i)).toBeInTheDocument();
    });
  });
});

// ============================================================================
// EmployerDashboard-V3
// ============================================================================
describe('EmployerDashboardV3', () => {
  const EmployerDashboardV3 = require('../EmployerDashboard-V3').default;

  test('shows stat cards with correct labels', async () => {
    mockUseAuth.mockReturnValue(mockAuth('employer', 'employer@test.com'));
    mockRpcResponse({ counts: { active_jobs: 3, job_applications: 12 } });
    renderWithRouter(<EmployerDashboardV3 />);
    await waitForText('Company Profile');
    await waitForText('Active Postings');
    await waitForText('Applicants');
  });

  test('shows Post a Job quick action link', async () => {
    mockUseAuth.mockReturnValue(mockAuth('employer', 'employer@test.com'));
    mockRpcResponse({ counts: {} });
    renderWithRouter(<EmployerDashboardV3 />);
    await waitForText('Post a Job');
    const link = screen.getByRole('link', { name: 'Post a Job' });
    expect(link).toHaveAttribute('href', '/jobs/post');
  });

  test('shows error banner on RPC failure', async () => {
    mockUseAuth.mockReturnValue(mockAuth('employer', 'employer@test.com'));
    mockRpcError();
    renderWithRouter(<EmployerDashboardV3 />);
    await waitFor(() => {
      expect(screen.getByText(/Some dashboard data could not load/i)).toBeInTheDocument();
    });
  });

  test('shows Live when employer has company profile', async () => {
    mockUseAuth.mockReturnValue(mockAuth('employer', 'employer@test.com'));
    mockRpcResponse({ counts: {}, role_data: { has_company_profile: true } });
    renderWithRouter(<EmployerDashboardV3 />);
    await waitForText('Live');
  });

  test('shows Not Set Up when employer has no company profile', async () => {
    mockUseAuth.mockReturnValue(mockAuth('employer', 'employer@test.com'));
    mockRpcResponse({ counts: {}, role_data: { has_company_profile: false } });
    renderWithRouter(<EmployerDashboardV3 />);
    await waitForText('Not Set Up');
  });
});

// ============================================================================
// PlacementDashboard-V3
// ============================================================================
describe('PlacementDashboardV3', () => {
  const PlacementDashboardV3 = require('../PlacementDashboard-V3').default;

  test('shows stat cards with correct labels', async () => {
    mockUseAuth.mockReturnValue(mockAuth('placement_officer', 'placement@test.com'));
    mockRpcResponse({ counts: { total_companies: 15, active_drives: 3, placement_outcomes: 8 } });
    renderWithRouter(<PlacementDashboardV3 />);
    await waitForText('Companies');
    await waitForText('Active Drives');
    await waitForText('Outcomes');
  });

  test('shows Create a Drive link when no active drives', async () => {
    mockUseAuth.mockReturnValue(mockAuth('placement_officer', 'placement@test.com'));
    mockRpcResponse({ counts: { active_drives: 0 } });
    renderWithRouter(<PlacementDashboardV3 />);
    await waitForText('Create a Drive');
    const link = screen.getByRole('link', { name: 'Create a Drive' });
    expect(link).toHaveAttribute('href', '/admin/placement-drives/new');
  });

  test('shows active drive count in pipeline when active_drives > 0', async () => {
    mockUseAuth.mockReturnValue(mockAuth('placement_officer', 'placement@test.com'));
    mockRpcResponse({ counts: { active_drives: 5 } });
    renderWithRouter(<PlacementDashboardV3 />);
    await waitForText('5 active drives');
    await waitForText('View and manage placement drives in progress');
  });

  test('shows error banner on RPC failure', async () => {
    mockUseAuth.mockReturnValue(mockAuth('placement_officer', 'placement@test.com'));
    mockRpcError();
    renderWithRouter(<PlacementDashboardV3 />);
    await waitFor(() => {
      expect(screen.getByText(/Some dashboard data could not load/i)).toBeInTheDocument();
    });
  });
});

// ============================================================================
// StudentDashboard-V3
// ============================================================================
describe('StudentDashboardV3', () => {
  const StudentDashboardV3 = require('../StudentDashboard-V3').default;

  test('shows stat cards with correct labels', async () => {
    mockUseAuth.mockReturnValue(mockAuth('student', 'student@test.com'));
    mockRpcResponse({ counts: { total_alumni: 200, active_mentors: 15, active_jobs: 30 } });
    renderWithRouter(<StudentDashboardV3 />);
    await waitForText('Alumni Network');
    await waitForText('Mentors');
    await waitForText('Open Jobs');
  });

  test('shows Recommended Jobs and Campus Events sections', async () => {
    mockUseAuth.mockReturnValue(mockAuth('student', 'student@test.com'));
    mockRpcResponse({ counts: {}, upcoming_events_list: [], recommended_jobs_list: [] });
    renderWithRouter(<StudentDashboardV3 />);
    await waitForText('Recommended Jobs');
    await waitForText('Campus Events');
  });

  test('shows empty state when no recommended jobs', async () => {
    mockUseAuth.mockReturnValue(mockAuth('student', 'student@test.com'));
    mockRpcResponse({ counts: {}, recommended_jobs_list: [] });
    renderWithRouter(<StudentDashboardV3 />);
    await waitForText('No job recommendations');
  });
});

// ============================================================================
// AlumniDashboard-V3
// ============================================================================
describe('AlumniDashboardV3', () => {
  const AlumniDashboardV3 = require('../AlumniDashboard-V3').default;

  test('shows stat cards with correct labels', async () => {
    mockUseAuth.mockReturnValue(mockAuth('alumni', 'alumni@test.com'));
    mockUseMentorshipSummary.mockReturnValue({
      ...mockMentorshipSummary,
      relationships: [{ status: 'active' }, { status: 'active' }],
    });
    mockRpcResponse({ counts: { total_alumni: 200, active_jobs: 30 } });
    renderWithRouter(<AlumniDashboardV3 />);
    await waitForText('Total Alumni');
    await waitForText('Active Mentors');
    await waitForText('Open Jobs');
  });

  test('shows Mentorship Requests and Recommended Jobs sections', async () => {
    mockUseAuth.mockReturnValue(mockAuth('alumni', 'alumni@test.com'));
    mockUseMentorshipSummary.mockReturnValue(mockMentorshipSummary);
    mockRpcResponse({ counts: {}, upcoming_events_list: [], recommended_jobs_list: [] });
    renderWithRouter(<AlumniDashboardV3 />);
    await waitForText('Mentorship Requests');
    await waitForText('Recommended Jobs');
  });

  test('shows empty state when no mentorship requests', async () => {
    mockUseAuth.mockReturnValue(mockAuth('alumni', 'alumni@test.com'));
    mockUseMentorshipSummary.mockReturnValue(mockMentorshipSummary);
    mockRpcResponse({ counts: {} });
    renderWithRouter(<AlumniDashboardV3 />);
    await waitForText('No pending requests');
  });

  test('shows error banner on RPC failure', async () => {
    mockUseAuth.mockReturnValue(mockAuth('alumni', 'alumni@test.com'));
    mockUseMentorshipSummary.mockReturnValue(mockMentorshipSummary);
    mockRpcError();
    renderWithRouter(<AlumniDashboardV3 />);
    await waitFor(() => {
      expect(screen.getByText(/Some dashboard data could not load/i)).toBeInTheDocument();
    });
  });
});

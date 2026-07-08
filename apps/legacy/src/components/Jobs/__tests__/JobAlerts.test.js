/**
 * @fileoverview Unit tests for JobAlerts component
 * Covers: loading state, empty state, alert list rendering, form interactions
 * Personas: @QAEngineer + @DebugDeep
 */
/* eslint-disable testing-library/no-wait-for-multiple-assertions, jest/no-conditional-expect */

import React from 'react';
import { render, screen, waitFor, fireEvent, cleanup } from '@testing-library/react';
import { act } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import JobAlerts from '../JobAlerts';
import * as jobService from '../../../services/jobService';

const queryClient = new QueryClient({
  defaultOptions: { queries: { retry: false } },
});

const renderWithQueryClient = (ui) => render(<QueryClientProvider client={queryClient}>{ui}</QueryClientProvider>);

// ─── Mocks ──────────────────────────────────────────────────────────────────

const mockNavigate = jest.fn();
const mockShowSuccess = jest.fn();
const mockShowError = jest.fn();
const mockUser = { id: 'test-user-id' };
const mockProfile = { id: 'test-user-id', headline: 'Test User' };

jest.mock('react-router-dom', () => ({
  useNavigate: () => mockNavigate,
}));

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    user: mockUser,
    profile: mockProfile,
  }),
}));

jest.mock('../../common/NotificationCenter', () => ({
  useNotification: () => ({
    showSuccess: mockShowSuccess,
    showError: mockShowError,
  }),
}));

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn().mockResolvedValue({ data: [], error: null }),
  },
}));

jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { log: jest.fn(), error: jest.fn() },
}));

jest.mock('../../../services/jobService', () => ({
  fetchJobAlerts: jest.fn(),
  createJobAlert: jest.fn(),
  updateJobAlert: jest.fn(),
  deleteJobAlert: jest.fn(),
}));

jest.mock('../../../services/groqService', () => ({
  generateJobAlertSuggestions: jest.fn().mockResolvedValue({ suggestions: [] }),
}));

jest.mock('../../../hooks/useFeatureFlag', () => ({
  useFeatureFlag: () => true,
}));

// ─── Helpers ──────────────────────────────────────────────────────────────

async function renderWithAsyncEffects(ui) {
  const view = render(ui);
  await act(async () => {
    await new Promise(resolve => setTimeout(resolve, 50));
  });
  return view;
}

// ─── Test Suite ───────────────────────────────────────────────────────────

describe('JobAlerts', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  afterEach(() => {
    cleanup();
    jest.restoreAllMocks();
  });

  test('renders loading state initially', () => {
    jobService.fetchJobAlerts.mockImplementation(() => new Promise(() => {}));
    renderWithQueryClient(<JobAlerts />);
    expect(screen.getByText(/Loading/i)).toBeInTheDocument();
  });

  test('fetches and displays alerts on mount', async () => {
    const mockAlerts = [
      {
        id: 'alert-1',
        alert_name: 'Software Engineer Alert',
        keywords: ['react', 'node'],
        location: 'Bangalore',
        job_type: 'full-time',
        experience_level: 'mid',
        frequency: 'weekly',
        is_active: true,
        created_at: '2026-01-01T00:00:00Z',
      },
    ];

    jobService.fetchJobAlerts.mockResolvedValue({
      success: true,
      data: mockAlerts,
    });

    await renderWithAsyncEffects(<JobAlerts />);

    expect(screen.getByText('Software Engineer Alert')).toBeInTheDocument();
    expect(screen.getByText(/Bangalore/i)).toBeInTheDocument();
    expect(screen.getByText('Active')).toBeInTheDocument();
  });

  test('shows empty state when no alerts exist', async () => {
    jobService.fetchJobAlerts.mockResolvedValue({ success: true, data: [] });
    await renderWithAsyncEffects(<JobAlerts />);

    expect(screen.getByText(/No job alerts yet/i)).toBeInTheDocument();
    expect(screen.getByText(/Create Your First Alert/i)).toBeInTheDocument();
  });

  test('shows error state when fetch fails', async () => {
    jobService.fetchJobAlerts.mockResolvedValue({
      success: false,
      error: 'Database error',
    });

    await renderWithAsyncEffects(<JobAlerts />);

    expect(screen.getByText(/Could not load your alerts/i)).toBeInTheDocument();
  });

  test('opens create form when create button clicked', async () => {
    jobService.fetchJobAlerts.mockResolvedValue({ success: true, data: [] });
    await renderWithAsyncEffects(<JobAlerts />);

    expect(screen.getByText(/Create Your First Alert/i)).toBeInTheDocument();

    fireEvent.click(screen.getByText(/Create Your First Alert/i));

    await waitFor(() => {
      expect(screen.getByLabelText(/Alert Title/i)).toBeInTheDocument();
    });
  });

  test('validates alert title is required', async () => {
    jobService.fetchJobAlerts.mockResolvedValue({ success: true, data: [] });
    await renderWithAsyncEffects(<JobAlerts />);

    expect(screen.getByText(/Create Your First Alert/i)).toBeInTheDocument();

    fireEvent.click(screen.getByText(/Create Your First Alert/i));

    await waitFor(() => {
      expect(screen.getByLabelText(/Alert Title/i)).toBeInTheDocument();
    });

    const saveBtns = screen.getAllByRole('button', { name: /Create Alert/i });
    const saveBtn = saveBtns[saveBtns.length - 1];
    fireEvent.click(saveBtn);

    await waitFor(() => {
      expect(mockShowError).toHaveBeenCalledWith(
        expect.stringMatching(/alert title|name/i)
      );
    });
  });

  test('deletes alert after confirmation', async () => {
    const mockAlerts = [
      {
        id: 'alert-del',
        alert_name: 'Delete Me',
        keywords: ['python'],
        location: 'Mumbai',
        job_type: 'contract',
        experience_level: 'senior',
        frequency: 'daily',
        is_active: false,
        created_at: '2026-01-01T00:00:00Z',
      },
    ];

    jobService.fetchJobAlerts.mockResolvedValue({ success: true, data: mockAlerts });
    jobService.deleteJobAlert.mockResolvedValue({ success: true });

    await renderWithAsyncEffects(<JobAlerts />);

    expect(screen.getByText('Delete Me')).toBeInTheDocument();

    const deleteBtn = screen.getByRole('button', { name: /delete alert/i });
    fireEvent.click(deleteBtn);

    await waitFor(() => {
      expect(screen.getByText(/Are you sure you want to delete this alert/i)).toBeInTheDocument();
    });

    const confirmBtn = screen.getByRole('button', { name: /delete$/i });
    fireEvent.click(confirmBtn);

    await waitFor(() => {
      expect(jobService.deleteJobAlert).toHaveBeenCalledWith('alert-del');
    });
  });
});

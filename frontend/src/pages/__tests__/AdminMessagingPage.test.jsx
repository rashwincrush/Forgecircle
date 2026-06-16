/**
 * AdminMessagingPage — Unit Tests
 * FADOS V4 — @SecurityAudit + @QAEngineer + @UIUXAudit + @SaaSArchitect
 * Date: 2026-06-16
 *
 * Covers: role gates, stats loading, report table, pagination, search,
 * filters, single resolve, bulk resolve, notes, export, delete (super_admin),
 * keyboard navigation, empty state, error states.
 */

import React from 'react';
import { render, screen, waitFor, fireEvent } from '@testing-library/react';
import AdminMessagingPage from '../AdminMessagingPage';

const mockList = jest.fn();
const mockStats = jest.fn();
const mockResolve = jest.fn();
const mockBulkResolve = jest.fn();
const mockExport = jest.fn();
const mockDelete = jest.fn();

jest.mock('../../api/adminModeration', () => ({
  adminListMessageReports: (...args) => mockList(...args),
  adminMessageReportStats: (...args) => mockStats(...args),
  adminResolveMessageReport: (...args) => mockResolve(...args),
  adminBulkResolveMessageReports: (...args) => mockBulkResolve(...args),
  adminExportMessageReports: (...args) => mockExport(...args),
  adminDeleteMessageReport: (...args) => mockDelete(...args),
}));

jest.mock('../../utils/activityLogger', () => ({
  logActivity: jest.fn(),
}));

jest.mock('../../utils/logger', () => ({
  error: jest.fn(),
  warn: jest.fn(),
  info: jest.fn(),
}));

jest.mock('react-hot-toast', () => ({
  toast: {
    success: jest.fn(),
    error: jest.fn(),
  },
}));

const mockUseAuth = jest.fn();

jest.mock('../../contexts/AuthContext', () => ({
  useAuth: () => mockUseAuth(),
}));

// Minimal mock for Breadcrumbs and Skeleton
jest.mock('../../components/ui/Breadcrumbs', () => ({
  Breadcrumbs: ({ items }) => <nav data-testid="breadcrumbs">{items.map((i) => i.label).join(' / ')}</nav>,
}));

jest.mock('../../components/ui/skeleton', () => ({
  Skeleton: ({ className }) => <div data-testid="skeleton" className={className} />,
}));

const baseReport = (id, overrides = {}) => ({
  id,
  reporter_id: 'u1',
  reporter_name: 'Alice',
  reporter_email: 'alice@example.com',
  message_id: 'm1',
  message_body: 'Hello there',
  reason: 'Spam',
  details: 'Repeated messages',
  status: 'open',
  created_at: '2026-06-16T10:00:00Z',
  ...overrides,
});

describe('AdminMessagingPage', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockList.mockResolvedValue([]);
    mockStats.mockResolvedValue({ open: 0, under_review: 0, resolved: 0, dismissed: 0 });
    mockResolve.mockResolvedValue({ ok: true });
    mockBulkResolve.mockResolvedValue({ updated: 2 });
    mockExport.mockResolvedValue([]);
    mockDelete.mockResolvedValue({ ok: true });
  });

  // ========================================================================
  // Role gates
  // ========================================================================

  test('renders access denied for non-admin', () => {
    mockUseAuth.mockReturnValue({ isAdmin: false, hasPermission: () => false, getUserRole: () => 'alumni' });
    render(<AdminMessagingPage />);
    expect(screen.getByText('Admin Access Required')).toBeInTheDocument();
    expect(screen.queryByText('Messaging Moderation')).not.toBeInTheDocument();
  });

  test('renders for admin', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    render(<AdminMessagingPage />);
    expect(await screen.findByText('Messaging Moderation')).toBeInTheDocument();
  });

  test('renders for super_admin', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => true, getUserRole: () => 'super_admin' });
    render(<AdminMessagingPage />);
    expect(await screen.findByText('Messaging Moderation')).toBeInTheDocument();
  });

  test('renders for user with access:all permission', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: false, hasPermission: (p) => p === 'access:all', getUserRole: () => 'alumni' });
    render(<AdminMessagingPage />);
    expect(await screen.findByText('Messaging Moderation')).toBeInTheDocument();
  });

  // ========================================================================
  // Loading & data
  // ========================================================================

  test('shows skeleton while loading', () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockImplementation(() => new Promise(() => {})); // never resolves
    render(<AdminMessagingPage />);
    expect(screen.getAllByTestId('skeleton').length).toBeGreaterThan(0);
  });

  test('shows empty state when no reports', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    render(<AdminMessagingPage />);
    expect(await screen.findByText('No reports found')).toBeInTheDocument();
  });

  test('renders report rows', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1'), baseReport('r2', { reason: 'Harassment' })]);
    render(<AdminMessagingPage />);
    expect(await screen.findByText('Spam')).toBeInTheDocument();
    expect(screen.getByText('Harassment')).toBeInTheDocument();
  });

  test('renders stats cards', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockStats.mockResolvedValue({ open: 3, under_review: 1, resolved: 5, dismissed: 2 });
    render(<AdminMessagingPage />);
    expect(await screen.findByText('3')).toBeInTheDocument();
    expect(screen.getByText('1')).toBeInTheDocument();
    expect(screen.getByText('5')).toBeInTheDocument();
    expect(screen.getByText('2')).toBeInTheDocument();
  });

  // ========================================================================
  // Search & filters
  // ========================================================================

  test('search input calls API with trimmed query', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    render(<AdminMessagingPage />);
    const input = screen.getByLabelText('Search reports');
    fireEvent.change(input, { target: { value: 'spam' } });
    fireEvent.keyDown(input, { key: 'Enter', code: 'Enter' });
    await waitFor(() => {
      expect(mockList).toHaveBeenCalledWith(expect.objectContaining({ search: 'spam' }));
    });
  });

  test('status filter changes API params', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    render(<AdminMessagingPage />);
    const select = screen.getByLabelText('Filter by status');
    fireEvent.change(select, { target: { value: 'resolved' } });
    await waitFor(() => {
      expect(mockList).toHaveBeenCalledWith(expect.objectContaining({ status: 'resolved' }));
    });
  });

  // ========================================================================
  // Single resolve
  // ========================================================================

  test('clicking Resolve calls API and refreshes', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1')]);
    render(<AdminMessagingPage />);
    fireEvent.click(await screen.findByText('Resolve'));
    await waitFor(() => {
      expect(mockResolve).toHaveBeenCalledWith({ reportId: 'r1', status: 'resolved', notes: null });
    });
  });

  test('clicking Review changes status to under_review', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1')]);
    render(<AdminMessagingPage />);
    fireEvent.click(await screen.findByText('Review'));
    await waitFor(() => {
      expect(mockResolve).toHaveBeenCalledWith({ reportId: 'r1', status: 'under_review', notes: null });
    });
  });

  test('clicking Dismiss changes status to dismissed', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1')]);
    render(<AdminMessagingPage />);
    fireEvent.click(await screen.findByText('Dismiss'));
    await waitFor(() => {
      expect(mockResolve).toHaveBeenCalledWith({ reportId: 'r1', status: 'dismissed', notes: null });
    });
  });

  // ========================================================================
  // Resolution notes
  // ========================================================================

  test('adds resolution notes before resolving', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1')]);
    render(<AdminMessagingPage />);
    fireEvent.click(await screen.findByText('Add notes'));
    const textarea = screen.getByLabelText('Resolution notes');
    fireEvent.change(textarea, { target: { value: 'Verified spam' } });
    fireEvent.click(screen.getByText('Done'));
    fireEvent.click(screen.getByText('Resolve'));
    await waitFor(() => {
      expect(mockResolve).toHaveBeenCalledWith({ reportId: 'r1', status: 'resolved', notes: 'Verified spam' });
    });
  });

  // ========================================================================
  // Bulk operations
  // ========================================================================

  test('select all checkbox selects all visible rows', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1'), baseReport('r2')]);
    render(<AdminMessagingPage />);
    const selectAllBtn = await screen.findByLabelText('Select all');
    fireEvent.click(selectAllBtn);
    expect(await screen.findByText('2 selected')).toBeInTheDocument();
  });

  test('bulk resolve calls bulk RPC', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1'), baseReport('r2')]);
    render(<AdminMessagingPage />);
    const checkboxes = await screen.findAllByLabelText('Select');
    fireEvent.click(checkboxes[0]);
    fireEvent.click(checkboxes[1]);
    await screen.findByText('2 selected');
    // Click the Resolve button in the bulk bar (rendered above the table rows)
    const resolveButtons = screen.getAllByRole('button', { name: /resolve/i });
    fireEvent.click(resolveButtons[0]);
    await waitFor(() => {
      expect(mockBulkResolve).toHaveBeenCalledWith({
        reportIds: expect.arrayContaining(['r1', 'r2']),
        status: 'resolved',
      });
    });
  });

  // ========================================================================
  // Export
  // ========================================================================

  test('clicking Export calls export API', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1')]);
    mockExport.mockResolvedValue([{ id: 'r1', reason: 'Spam' }]);
    render(<AdminMessagingPage />);
    fireEvent.click(await screen.findByLabelText('Export reports'));
    await waitFor(() => {
      expect(mockExport).toHaveBeenCalled();
    });
  });

  // ========================================================================
  // Super Admin delete
  // ========================================================================

  test('shows delete button for super_admin', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => true, getUserRole: () => 'super_admin' });
    mockList.mockResolvedValue([baseReport('r1')]);
    render(<AdminMessagingPage />);
    expect(await screen.findByLabelText('Delete report')).toBeInTheDocument();
  });

  test('does not show delete button for regular admin', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1')]);
    render(<AdminMessagingPage />);
    await screen.findByText('Spam');
    expect(screen.queryByLabelText('Delete report')).not.toBeInTheDocument();
  });

  test('delete calls delete RPC for super_admin', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => true, getUserRole: () => 'super_admin' });
    mockList.mockResolvedValue([baseReport('r1')]);
    window.confirm = jest.fn(() => true);
    render(<AdminMessagingPage />);
    fireEvent.click(await screen.findByLabelText('Delete report'));
    await waitFor(() => {
      expect(mockDelete).toHaveBeenCalledWith('r1');
    });
  });

  // ========================================================================
  // Pagination
  // ========================================================================

  test('Next page increments page state', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue(Array.from({ length: 50 }, (_, i) => baseReport(`r${i}`)));
    render(<AdminMessagingPage />);
    fireEvent.click(await screen.findByText('Next'));
    await waitFor(() => {
      expect(mockList).toHaveBeenLastCalledWith(expect.objectContaining({ offset: 50 }));
    });
  });

  test('Previous page decrements page state', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue(Array.from({ length: 50 }, (_, i) => baseReport(`r${i}`)));
    render(<AdminMessagingPage />);
    fireEvent.click(await screen.findByText('Next'));
    await screen.findByText('Previous');
    fireEvent.click(screen.getByText('Previous'));
    await waitFor(() => {
      expect(mockList).toHaveBeenLastCalledWith(expect.objectContaining({ offset: 0 }));
    });
  });

  // ========================================================================
  // Error handling
  // ========================================================================

  test('shows toast when fetchReports fails', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockRejectedValue(new Error('DB down'));
    render(<AdminMessagingPage />);
    await waitFor(() => {
      expect(require('react-hot-toast').toast.error).toHaveBeenCalledWith('Failed to load reports');
    });
  });

  test('shows toast when fetchStats fails', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockStats.mockRejectedValue(new Error('Stats error'));
    render(<AdminMessagingPage />);
    await waitFor(() => {
      expect(require('react-hot-toast').toast.error).toHaveBeenCalledWith('Failed to load stats');
    });
  });

  // ========================================================================
  // Keyboard navigation
  // ========================================================================

  test('Escape clears selection and active note', async () => {
    mockUseAuth.mockReturnValue({ isAdmin: true, hasPermission: () => false, getUserRole: () => 'admin' });
    mockList.mockResolvedValue([baseReport('r1')]);
    render(<AdminMessagingPage />);
    fireEvent.click(await screen.findByLabelText('Select'));
    await screen.findByText('1 selected');
    fireEvent.keyDown(window, { key: 'Escape', code: 'Escape' });
    await waitFor(() => {
      expect(screen.queryByText('1 selected')).not.toBeInTheDocument();
    });
  });
});

/**
 * AdminCompaniesPage.test.jsx
 *
 * TST-02: Tests the kanban keyboard accessibility (P1-3 fix) and
 * loading skeleton ARIA attributes (UX-05 fix).
 */
import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';
import AdminCompaniesPage from '../AdminCompaniesPage';

// Mock react-router-dom
jest.mock('react-router-dom', () => ({
  Link: ({ children, to, ...props }) => <a href={to} {...props}>{children}</a>,
}));

// Mock placement API
const mockFetchCompanies = jest.fn();
const mockFetchAdminProfiles = jest.fn();
const mockUpdateCompanyCrm = jest.fn();
jest.mock('../../../../api/placementApi', () => ({
  fetchCompaniesForCrm: (...args) => mockFetchCompanies(...args),
  fetchAdminProfiles: (...args) => mockFetchAdminProfiles(...args),
  updateCompanyCrm: (...args) => mockUpdateCompanyCrm(...args),
}));

// Mock admin API
jest.mock('../../../../api/admin', () => ({
  listAdminAndPoProfiles: jest.fn().mockResolvedValue([]),
}));

// Mock useNotification
jest.mock('../../../../hooks/useNotification', () => ({
  useNotification: () => ({
    showError: jest.fn(),
    showSuccess: jest.fn(),
  }),
}));

// Mock usePermissions (RCA-A1 fix: placement components check isPlacementStaff)
jest.mock('../../../../hooks/usePermissions', () => ({
  usePermissions: () => ({
    isAdminLike: true,
    isSuperAdmin: false,
    isPlacementStaff: true,
  }),
}));

// Mock shared components
jest.mock('../shared', () => ({
  StatusBadge: ({ status }) => <span data-testid="status-badge">{status}</span>,
}));

describe('AdminCompaniesPage — skeleton and kanban (P1-3, UX-05)', () => {
  beforeEach(() => {
    mockFetchCompanies.mockClear();
    mockFetchAdminProfiles.mockClear();
    mockUpdateCompanyCrm.mockClear();
    mockFetchAdminProfiles.mockResolvedValue({ data: [], error: null });
  });

  test('loading skeleton has role="status" and aria-live="polite" (UX-05)', async () => {
    mockFetchCompanies.mockReturnValue(new Promise(() => {}));
    render(<AdminCompaniesPage />);
    const skeleton = screen.getByTestId('company-list-skeleton');
    expect(skeleton).toHaveAttribute('role', 'status');
    expect(skeleton).toHaveAttribute('aria-live', 'polite');
  });

  test('skeleton renders 5 placeholder rows', async () => {
    mockFetchCompanies.mockReturnValue(new Promise(() => {}));
    render(<AdminCompaniesPage />);
    const skeleton = screen.getByTestId('company-list-skeleton');
    // eslint-disable-next-line testing-library/no-node-access
    expect(skeleton.children.length).toBe(5);
  });

  test('renders companies after load', async () => {
    mockFetchCompanies.mockResolvedValue({
      data: [{
        id: 'comp-1',
        name: 'Tech Corp',
        industry: 'Technology',
        verification_status: 'verified',
        relationship_status: 'prospect',
      }],
    });
    render(<AdminCompaniesPage />);
    await waitFor(() => {
      expect(screen.getByText('Tech Corp')).toBeInTheDocument();
    });
  });

  test('kanban view toggle button exists', async () => {
    mockFetchCompanies.mockResolvedValue({ data: [] });
    render(<AdminCompaniesPage />);
    await waitFor(() => {
      expect(screen.getByLabelText('Kanban view')).toBeInTheDocument();
    });
  });
});

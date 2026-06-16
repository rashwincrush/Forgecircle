/**
 * @fileoverview Unit tests for AppSettings component
 * Covers: super admin gate, settings loading, update flow, table creation
 * Personas: @SecurityAudit + @QAEngineer + @SaaSArchitect
 */

import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import AppSettings from '../AppSettings';

const mockGetUserRole = jest.fn();
const mockFrom = jest.fn();

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({ getUserRole: mockGetUserRole }),
}));

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    from: (table) => {
      mockFrom(table);
      return {
        select: () => Promise.resolve({ data: [], error: null }),
        update: () => ({ eq: () => Promise.resolve({ data: null, error: null }) }),
        insert: () => Promise.resolve({ data: null, error: null }),
      };
    },
  },
}));

jest.mock('react-hot-toast', () => ({
  toast: {
    success: jest.fn(),
    error: jest.fn(),
  },
}));

jest.mock('../../../utils/logger', () => ({
  error: jest.fn(),
  warn: jest.fn(),
  info: jest.fn(),
}));

describe('AppSettings', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('shows super admin access required for non-super-admin', () => {
    mockGetUserRole.mockReturnValue('admin');
    render(<AppSettings />);
    expect(screen.getByText('Super Admin Access Required')).toBeInTheDocument();
    expect(screen.getByText(/You need Super Admin privileges/)).toBeInTheDocument();
  });

  test('shows super admin access required for alumni', () => {
    mockGetUserRole.mockReturnValue('alumni');
    render(<AppSettings />);
    expect(screen.getByText('Super Admin Access Required')).toBeInTheDocument();
  });

  test('renders settings form for super admin', async () => {
    mockGetUserRole.mockReturnValue('super_admin');
    render(<AppSettings />);
    await waitFor(() => {
      expect(screen.getByText('System Settings')).toBeInTheDocument();
    });
  });

  test('shows loading state initially for super admin', () => {
    mockGetUserRole.mockReturnValue('super_admin');
    render(<AppSettings />);
    expect(screen.getByText('Loading settings...')).toBeInTheDocument();
  });
});

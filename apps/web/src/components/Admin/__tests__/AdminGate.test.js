/**
 * @fileoverview Unit tests for AdminGate component
 * Covers: role-based access control, loading state, redirect behavior
 * Personas: @SecurityAudit + @QAEngineer + @DebugDeep
 */

import React from 'react';
import { render, screen } from '@testing-library/react';
import AdminGate from '../AdminGate';

const mockNavigate = jest.fn();
const mockGetUserRole = jest.fn();
const mockUseAuth = jest.fn();

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => mockUseAuth(),
}));

jest.mock('react-router-dom', () => ({
  Navigate: ({ to }) => {
    mockNavigate(to);
    return <div data-testid="navigate">Redirecting to {to}</div>;
  },
}));

const TestChild = () => <div data-testid="protected-content">Protected</div>;

describe('AdminGate', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('renders loading state when auth is loading', () => {
    mockUseAuth.mockReturnValue({ loading: true, getUserRole: mockGetUserRole });
    render(
      <AdminGate><TestChild /></AdminGate>
    );
    expect(screen.getByText('Loading…')).toBeInTheDocument();
    expect(screen.queryByTestId('protected-content')).not.toBeInTheDocument();
  });

  test('renders children for admin role', () => {
    mockUseAuth.mockReturnValue({ loading: false, getUserRole: () => 'admin' });
    render(
      <AdminGate><TestChild /></AdminGate>
    );
    expect(screen.getByTestId('protected-content')).toBeInTheDocument();
  });

  test('renders children for super_admin role', () => {
    mockUseAuth.mockReturnValue({ loading: false, getUserRole: () => 'super_admin' });
    render(
      <AdminGate><TestChild /></AdminGate>
    );
    expect(screen.getByTestId('protected-content')).toBeInTheDocument();
  });

  test('redirects non-admin to home', () => {
    mockUseAuth.mockReturnValue({ loading: false, getUserRole: () => 'alumni' });
    render(
      <AdminGate><TestChild /></AdminGate>
    );
    expect(mockNavigate).toHaveBeenCalledWith('/');
    expect(screen.queryByTestId('protected-content')).not.toBeInTheDocument();
  });

  test('redirects student to home', () => {
    mockUseAuth.mockReturnValue({ loading: false, getUserRole: () => 'student' });
    render(
      <AdminGate><TestChild /></AdminGate>
    );
    expect(mockNavigate).toHaveBeenCalledWith('/');
  });

  test('redirects employer to home', () => {
    mockUseAuth.mockReturnValue({ loading: false, getUserRole: () => 'employer' });
    render(
      <AdminGate><TestChild /></AdminGate>
    );
    expect(mockNavigate).toHaveBeenCalledWith('/');
  });

  test('defaults to alumni when getUserRole is undefined', () => {
    mockUseAuth.mockReturnValue({ loading: false, getUserRole: undefined });
    render(
      <AdminGate><TestChild /></AdminGate>
    );
    expect(mockNavigate).toHaveBeenCalledWith('/');
  });

  test('handles null role gracefully', () => {
    mockUseAuth.mockReturnValue({ loading: false, getUserRole: () => null });
    render(
      <AdminGate><TestChild /></AdminGate>
    );
    expect(mockNavigate).toHaveBeenCalledWith('/');
  });

  test('redirects placement_officer to home', () => {
    mockUseAuth.mockReturnValue({ loading: false, getUserRole: () => 'placement_officer' });
    render(
      <AdminGate><TestChild /></AdminGate>
    );
    expect(mockNavigate).toHaveBeenCalledWith('/');
    expect(screen.queryByTestId('protected-content')).not.toBeInTheDocument();
  });
});

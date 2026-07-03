/**
 * @fileoverview Unit tests for ProtectedRoute component
 * Covers: admin route guards, role-based access, redirect behavior
 * Personas: @SecurityAudit + @QAEngineer + @DebugDeep
 */

import React from 'react';
import { render, screen } from '@testing-library/react';
import { MemoryRouter, Route, Routes } from 'react-router-dom';
import ProtectedRoute from '../ProtectedRoute';

const mockUseAuth = jest.fn();

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => mockUseAuth(),
}));

const TestChild = () => <div data-testid="protected-content">Protected</div>;

const renderWithRouter = (initialRoute, role, permissions = [], isAuthenticated = true) => {
  mockUseAuth.mockReturnValue({
    loading: false,
    isAuthenticated,
    userRole: role,
    getUserRole: () => role,
    hasPermission: (p) => permissions.includes(p),
    session: { user: { email_confirmed_at: new Date().toISOString() } },
  });

  return render(
    <MemoryRouter initialEntries={[initialRoute]}>
      <Routes>
        <Route path="/admin/messaging" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><TestChild /></ProtectedRoute>} />
        <Route path="/admin/notifications" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><TestChild /></ProtectedRoute>} />
        <Route path="/admin/worklist" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><TestChild /></ProtectedRoute>} />
        <Route path="/admin/super-admin" element={<ProtectedRoute allowRoles={['super_admin']} requiredPermission="manage_settings"><TestChild /></ProtectedRoute>} />
        <Route path="/access-denied" element={<div data-testid="access-denied">Access Denied</div>} />
        <Route path="/dashboard" element={<div data-testid="dashboard">Dashboard</div>} />
        <Route path="/login" element={<div data-testid="login">Login</div>} />
      </Routes>
    </MemoryRouter>
  );
};

describe('ProtectedRoute admin route guards', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test.each(['admin', 'super_admin'])('allows %s to access /admin/messaging', (role) => {
    renderWithRouter('/admin/messaging', role, ['access:all']);
    expect(screen.getByTestId('protected-content')).toBeInTheDocument();
  });

  test.each(['admin', 'super_admin'])('allows %s to access /admin/notifications', (role) => {
    renderWithRouter('/admin/notifications', role, ['access:all']);
    expect(screen.getByTestId('protected-content')).toBeInTheDocument();
  });

  test.each(['admin', 'super_admin'])('allows %s to access /admin/worklist', (role) => {
    renderWithRouter('/admin/worklist', role, ['access:all']);
    expect(screen.getByTestId('protected-content')).toBeInTheDocument();
  });

  test.each(['alumni', 'student', 'employer', 'placement_officer'])('redirects %s away from /admin/messaging', (role) => {
    renderWithRouter('/admin/messaging', role);
    expect(screen.getByTestId('dashboard')).toBeInTheDocument();
  });

  test.each(['alumni', 'student', 'employer', 'admin', 'placement_officer'])('redirects %s away from /admin/super-admin', (role) => {
    renderWithRouter('/admin/super-admin', role, role === 'admin' ? ['access:all'] : []);
    // ProtectedRoute redirects allowRoles mismatches to /dashboard for better UX.
    expect(screen.getByTestId('dashboard')).toBeInTheDocument();
  });

  test('redirects unauthenticated users to login', () => {
    renderWithRouter('/admin/messaging', 'alumni', [], false);
    expect(screen.getByTestId('login')).toBeInTheDocument();
  });

  test('super_admin can access /admin/super-admin', () => {
    renderWithRouter('/admin/super-admin', 'super_admin', ['manage_settings', 'access:all']);
    expect(screen.getByTestId('protected-content')).toBeInTheDocument();
  });
});

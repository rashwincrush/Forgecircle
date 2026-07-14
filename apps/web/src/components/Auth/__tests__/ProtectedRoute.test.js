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
const roleHomeTestId = (role) => `home-${(role || 'alumni').replace(/_/g, '-')}`;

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
        <Route path="/alumni-dashboard" element={<div data-testid="home-alumni">Alumni Home</div>} />
        <Route path="/student-dashboard" element={<div data-testid="home-student">Student Home</div>} />
        <Route path="/employer-dashboard" element={<div data-testid="home-employer">Employer Home</div>} />
        <Route path="/admin-dashboard" element={<div data-testid="home-admin">Admin Home</div>} />
        <Route path="/super-admin-dashboard" element={<div data-testid="home-super-admin">Super Admin Home</div>} />
        <Route path="/placement-dashboard" element={<div data-testid="home-placement-officer">Placement Home</div>} />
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
    expect(screen.getByTestId(roleHomeTestId(role))).toBeInTheDocument();
  });

  test.each(['alumni', 'student', 'employer', 'admin', 'placement_officer'])('redirects %s away from /admin/super-admin', (role) => {
    renderWithRouter('/admin/super-admin', role, role === 'admin' ? ['access:all'] : []);
    expect(screen.getByTestId(roleHomeTestId(role))).toBeInTheDocument();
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

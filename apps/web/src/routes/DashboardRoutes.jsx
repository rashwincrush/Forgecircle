import React, { lazy } from 'react';
import { Route, Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { getRoleHomePath } from '../utils/roles';
import ProtectedRoute from '../components/Auth/ProtectedRoute';

// Dashboard Components
const AlumniDashboardV3 = lazy(() => import('../components/Dashboard/AlumniDashboard-V3'));
const AdminDashboardV3 = lazy(() => import('../components/Dashboard/AdminDashboard-V3'));
const PlacementDashboardV3 = lazy(() => import('../components/Dashboard/PlacementDashboard-V3'));
const EmployerDashboardV3 = lazy(() => import('../components/Dashboard/EmployerDashboard-V3'));
const StudentDashboardV3 = lazy(() => import('../components/Dashboard/StudentDashboard-V3'));
const SuperAdminDashboardV3 = lazy(() => import('../components/Dashboard/SuperAdminDashboard-V3'));

/**
 * DashboardRoutes — role-based dashboard routes.
 * Includes the /dashboard alias redirect and all V3 role-specific dashboards.
 */
export default function DashboardRoutes() {
  const { profile, user } = useAuth();
  const effectiveRole = profile?.role || user?.user_metadata?.role || 'alumni';
  const roleHomePath = getRoleHomePath(effectiveRole);
  const DashboardRedirect = () => <Navigate to={roleHomePath} replace />;

  return (
    <>
      {/* /dashboard is a one-way alias into the role-specific home — it must never
          be a redirect target itself, or it forms a cycle with the routes below. */}
      <Route path="/dashboard" element={
        <ProtectedRoute requiredPermission="access:dashboard"><DashboardRedirect /></ProtectedRoute>
      } />
      {/* V3 role-specific dashboard routes — each renders its own floating sidebar. */}
      <Route path="/alumni-dashboard" element={<ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:dashboard"><AlumniDashboardV3 /></ProtectedRoute>} />
      <Route path="/student-dashboard" element={<ProtectedRoute allowRoles={['student', 'admin', 'super_admin']} requiredPermission="access:dashboard"><StudentDashboardV3 /></ProtectedRoute>} />
      <Route path="/employer-dashboard" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="access:dashboard"><EmployerDashboardV3 /></ProtectedRoute>} />
      <Route path="/admin-dashboard" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:dashboard"><AdminDashboardV3 /></ProtectedRoute>} />
      <Route path="/super-admin-dashboard" element={<ProtectedRoute allowRoles={['super_admin']} requiredPermission="access:dashboard"><SuperAdminDashboardV3 /></ProtectedRoute>} />
      <Route path="/placement-dashboard" element={<ProtectedRoute allowRoles={['placement_officer', 'admin', 'super_admin']} requiredPermission="access:dashboard"><PlacementDashboardV3 /></ProtectedRoute>} />
      <Route path="/alumni-dashboard-v3" element={<ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:dashboard"><AlumniDashboardV3 /></ProtectedRoute>} />
    </>
  );
}

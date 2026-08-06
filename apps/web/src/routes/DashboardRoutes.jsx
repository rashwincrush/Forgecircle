import React, { lazy } from 'react';
import { Route, Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { getRoleHomePath } from '../utils/roleRouting';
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
  const { role, appContext, loading, user } = useAuth();
  const effectiveRole = role || 'alumni';
  const roleHomePath = getRoleHomePath(effectiveRole);
  // Wait for appContext to load before redirecting, otherwise role defaults
  // to 'alumni' and all users land on /alumni-dashboard.
  const DashboardRedirect = () => {
    if (loading || (user && !appContext)) {
      return <div className="flex items-center justify-center min-h-screen"><div className="spinner spinner-lg" /></div>;
    }
    return <Navigate to={roleHomePath} replace />;
  };

  // Role-based dashboard guard: redirects to the user's own home path if they
  // try to access another role's dashboard. Platform owners with access:all can
  // still view dashboards via the /dashboard alias (which redirects to their own
  // home), but direct URL access to other roles' dashboards is blocked.
  const RoleDashboardGuard = ({ allowedRoles, children }) => {
    if (loading || (user && !appContext)) {
      return <div className="flex items-center justify-center min-h-screen"><div className="spinner spinner-lg" /></div>;
    }
    if (!allowedRoles.includes(effectiveRole)) {
      return <Navigate to={roleHomePath} replace />;
    }
    return children;
  };

  return (
    <>
      {/* /dashboard is a one-way alias into the role-specific home — it must never
          be a redirect target itself, or it forms a cycle with the routes below. */}
      <Route path="/dashboard" element={
        <ProtectedRoute requiredPermission="access:dashboard"><DashboardRedirect /></ProtectedRoute>
      } />
      {/* V3 role-specific dashboard routes — each renders its own floating sidebar.
          RoleDashboardGuard ensures users can only see their own dashboard. */}
      <Route path="/alumni-dashboard" element={<ProtectedRoute requiredPermission="access:dashboard"><RoleDashboardGuard allowedRoles={['alumni']}><AlumniDashboardV3 /></RoleDashboardGuard></ProtectedRoute>} />
      <Route path="/student-dashboard" element={<ProtectedRoute requiredPermission="access:dashboard"><RoleDashboardGuard allowedRoles={['student']}><StudentDashboardV3 /></RoleDashboardGuard></ProtectedRoute>} />
      <Route path="/employer-dashboard" element={<ProtectedRoute requiredPermission="access:dashboard"><RoleDashboardGuard allowedRoles={['employer']}><EmployerDashboardV3 /></RoleDashboardGuard></ProtectedRoute>} />
      <Route path="/admin-dashboard" element={<ProtectedRoute requiredPermission="access:dashboard"><RoleDashboardGuard allowedRoles={['admin', 'institute_admin', 'institute_owner']}><AdminDashboardV3 /></RoleDashboardGuard></ProtectedRoute>} />
      <Route path="/super-admin-dashboard" element={<ProtectedRoute requiredPermission="access:dashboard"><RoleDashboardGuard allowedRoles={['platform_owner', 'platform_admin']}><SuperAdminDashboardV3 /></RoleDashboardGuard></ProtectedRoute>} />
      <Route path="/placement-dashboard" element={<ProtectedRoute requiredPermission="access:dashboard"><RoleDashboardGuard allowedRoles={['placement_officer']}><PlacementDashboardV3 /></RoleDashboardGuard></ProtectedRoute>} />
      <Route path="/alumni-dashboard-v3" element={<ProtectedRoute requiredPermission="access:dashboard"><RoleDashboardGuard allowedRoles={['alumni']}><AlumniDashboardV3 /></RoleDashboardGuard></ProtectedRoute>} />
    </>
  );
}

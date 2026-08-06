import React, { useEffect, lazy, Suspense } from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate, useLocation, useNavigate } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { RealtimeProvider } from './utils/supabase';
import { Toaster } from 'react-hot-toast';
import { ThemeProvider as MuiThemeProvider } from '@mui/material/styles';
import './App.css';
import './styles/brand-tokens.css';
import './styles/rtl.css';
import logger from './utils/logger';
import forgeCircleTheme from './styles/muiForgeCircleTheme';
import { useAuth, AuthProvider } from './contexts/AuthContext';
import { TenantProvider } from './contexts/TenantContext';
import { useTenantLocales } from './hooks/useTenantLocales';
import { MobileNavProvider } from './components/Layout/MobileNavContext';
import { RoleplayProvider } from './contexts/RoleplayContext';
import { ViewAsRoleProvider } from './contexts/ViewAsRoleContext';
import ViewAsRoleBanner from './components/shared/ViewAsRoleBanner';
import RoleplayBanner from './components/Founder/RoleplayBanner';
import { NotificationProvider } from './components/common/NotificationCenter';
import { ThemeProvider } from './hooks/useTheme';
import V3DashboardShell from './components/Layout/V3DashboardShell';
import AuthListener from './components/Auth/AuthListener';
import SessionExpiryWatcher from './components/Auth/SessionExpiryWatcher';
import ProtectedRoute from './components/Auth/ProtectedRoute';
import { ErrorBoundary } from './components/shared/ErrorBoundary';
import { getRoleHomePath } from './utils/roleRouting';

// Route modules (each owns its own lazy imports and feature-flag gating).
// React Router v7 requires <Routes> children to be <Route> or <React.Fragment>.
// These modules return route fragments, so AppContent invokes them during render
// and inserts the returned route elements directly instead of rendering custom
// route components as <Routes> children.
import PublicRoutes from './routes/PublicRoutes';
import useDashboardRoutes from './routes/DashboardRoutes';
import useAlumniRoutes from './routes/AlumniRoutes';
import useJobsRoutes from './routes/JobsRoutes';
import useEventsRoutes from './routes/EventsRoutes';
import useGroupsRoutes from './routes/GroupsRoutes';
import useMessagingRoutes from './routes/MessagingRoutes';
import useAdminRoutes from './routes/AdminRoutes';
import usePlacementRoutes from './routes/PlacementRoutes';
import useProfileRoutes from './routes/ProfileRoutes';
import useSupportRoutes from './routes/SupportRoutes';

// Lazy-loaded non-critical components (reduces initial bundle)
const SupportWidget = lazy(() => import('./components/support/SupportWidget'));
const DevRoleSwitcher = lazy(() => import('./components/Layout/DevRoleSwitcher'));
const CookieConsentBanner = lazy(() => import('./components/Privacy/CookieConsentBanner'));
const PWAInstallPrompt = lazy(() => import('./components/PWA/PWAInstallPrompt'));
const PWAMetaManager = lazy(() => import('./components/PWA/PWAMetaManager'));

// Misc lazy imports for routes that stay inline in App.js (auth flow + public pages)
const RejectionPage = lazy(() => import('./components/Auth/RejectionPage'));
const ApprovalPendingScreen = lazy(() => import('./components/Auth/ApprovalPendingScreen'));
const MFARequiredPage = lazy(() => import('./components/Auth/MFARequiredPage'));
const OnboardingWizard = lazy(() => import('./components/Onboarding/OnboardingWizard'));
const TermsOfService = lazy(() => import('./pages/TermsOfService'));
const PrivacyPolicy = lazy(() => import('./pages/PrivacyPolicy'));
const HelpCenter = lazy(() => import('./pages/HelpCenter'));
const ContactUs = lazy(() => import('./pages/ContactUs'));
const AccessDenied = lazy(() => import('./components/Auth/AccessDenied'));
const InstitutionSetupPage = lazy(() => import('./pages/InstitutionSetupPage'));
const InstitutionAdminPage = lazy(() => import('./pages/InstitutionAdminPage'));
const InstituteHomePage = lazy(() => import('./components/Institute/InstituteHomePage'));
const ExplorePage = lazy(() => import('./pages/ExplorePage'));
const SandboxRoute = lazy(() => import('./routes/SandboxRoute'));

// Create a client
const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 1000 * 60 * 5, // 5 minutes
      cacheTime: 1000 * 60 * 10, // 10 minutes
    },
  },
});

// Suspense fallback for lazy-loaded route pages
const PageSuspense = ({ children }) => (
  <Suspense
    fallback={
      <div className="flex items-center justify-center min-h-[60vh]">
        <div className="spinner spinner-lg" aria-hidden="true" />
      </div>
    }
  >
    {children}
  </Suspense>
);

// Catch-all redirect: send authenticated users to /dashboard and
// unauthenticated users to /login to avoid redirect loops.
function CatchAllRedirect() {
  const { isAuthenticated, loading } = useAuth();
  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-[60vh]">
        <div className="spinner spinner-lg" aria-hidden="true" />
      </div>
    );
  }
  return <Navigate to={isAuthenticated ? '/dashboard' : '/login'} replace />;
}

function AuthenticatedRoutesTree({ roleHomePath }) {
  const dashboardRoutes = useDashboardRoutes();
  const profileRoutes = useProfileRoutes();
  const eventsRoutes = useEventsRoutes();
  const jobsRoutes = useJobsRoutes();
  const alumniRoutes = useAlumniRoutes();
  const groupsRoutes = useGroupsRoutes();
  const messagingRoutes = useMessagingRoutes();
  const placementRoutes = usePlacementRoutes();
  const adminRoutes = useAdminRoutes();
  const supportRoutes = useSupportRoutes();

  return (
    <Routes>
      <Route path="/" element={<Navigate to={roleHomePath} replace />} />
      <Route path="/approval-pending" element={<ApprovalPendingScreen />} />
      <Route path="/onboarding" element={<ProtectedRoute skipOnboardingCheck><OnboardingWizard /></ProtectedRoute>} />
      <Route path="/terms-of-service" element={<TermsOfService />} />
      <Route path="/privacy-policy" element={<PrivacyPolicy />} />
      <Route path="/help" element={<HelpCenter />} />
      <Route path="/contact" element={<ContactUs />} />
      {/* Gate 2: self-serve institution signup blocked — redirect to /explore sandbox */}
      <Route path="/explore" element={<ExplorePage />} />
      {/* Sandbox experience — public but requires session param */}
      <Route path="/sandbox" element={<SandboxRoute />} />
      <Route path="/institution/signup" element={<Navigate to="/explore" replace />} />
      <Route path="/institution/setup" element={<ProtectedRoute requiredPermission="platform.tenants.manage"><InstitutionSetupPage /></ProtectedRoute>} />
      {/* F-T2-04 fix: Moved /admin/institution to /institute/admin — it has no AdminGate and
          must not use /admin/ prefix per route naming convention. Backward-compat redirect below. */}
      <Route path="/admin/institution" element={<Navigate to="/institute/admin" replace />} />
      <Route path="/institute/admin" element={<ProtectedRoute requiredPermission="tenant.settings.manage"><InstitutionAdminPage /></ProtectedRoute>} />
      {/* Institute home page — package-aware module dashboard for all roles */}
      <Route path="/institute-home" element={<ProtectedRoute><InstituteHomePage /></ProtectedRoute>} />
      {/* Route modules — inserted as real Route fragments for React Router v7 */}
      {dashboardRoutes}
      {profileRoutes}
      {eventsRoutes}
      {jobsRoutes}
      {alumniRoutes}
      {groupsRoutes}
      {messagingRoutes}
      {placementRoutes}
      {adminRoutes}
      {supportRoutes}
      <Route path="/rejection" element={<RejectionPage />} />
      {/* Legacy /pending-approval route redirects to canonical /approval-pending */}
      <Route path="/pending-approval" element={<Navigate to="/approval-pending" replace />} />
      {/* Note: /complete-profile is the canonical route, defined in ProfileRoutes */}
      <Route path="/access-denied" element={<AccessDenied />} />
      <Route path="/security/mfa-required" element={<MFARequiredPage />} />
      <Route path="*" element={<CatchAllRedirect />} />
    </Routes>
  );
}

function AppContent() {
  const { user, profile, loading, role, appContext, rejectionStatus, isReadOnlyAccount, isBlocked } = useAuth();
  const location = useLocation();
  const navigate = useNavigate();

  // Initialize tenant-scoped i18n locale (sets i18n.language + document dir/lang)
  useTenantLocales();

  // SEO: Dynamic page titles + noindex for admin/platform pages
  useEffect(() => {
    const path = location.pathname;
    const isAdminPage = path.startsWith('/platform') || path.startsWith('/admin') || path.startsWith('/founder-cockpit');

    // noindex,nofollow for internal admin pages
    let robotsMeta = document.querySelector('meta[name="robots"]');
    if (isAdminPage) {
      if (!robotsMeta) {
        robotsMeta = document.createElement('meta');
        robotsMeta.setAttribute('name', 'robots');
        document.head.appendChild(robotsMeta);
      }
      robotsMeta.setAttribute('content', 'noindex,nofollow');
    } else if (robotsMeta) {
      robotsMeta.setAttribute('content', 'index,follow');
    }

    // Dynamic page titles
    const titleMap = {
      '/platform': 'Platform Dashboard | ForgeCircle',
      '/platform/tenants': 'Tenants | ForgeCircle Admin',
      '/platform/packages': 'Packages | ForgeCircle Admin',
      '/platform/users': 'Platform Users | ForgeCircle Admin',
      '/platform/health': 'Platform Health | ForgeCircle Admin',
      '/platform/template-studio': 'Template Studio | ForgeCircle Admin',
      '/platform/access-control': 'Access Control | ForgeCircle Admin',
      '/platform/feature-coverage': 'Feature Coverage | ForgeCircle Admin',
      '/dashboard': 'Dashboard | ForgeCircle',
      '/jobs': 'Jobs | ForgeCircle',
      '/events': 'Events | ForgeCircle',
      '/groups': 'Groups | ForgeCircle',
      '/directory': 'Directory | ForgeCircle',
      '/mentorship': 'Mentorship | ForgeCircle',
      '/messages': 'Messages | ForgeCircle',
      '/profile': 'Profile | ForgeCircle',
      '/settings': 'Settings | ForgeCircle',
      '/help': 'Help Center | ForgeCircle',
      '/contact': 'Contact Us | ForgeCircle',
      '/login': 'Login | ForgeCircle',
    };
    const title = titleMap[path] || (isAdminPage ? 'Admin | ForgeCircle' : 'ForgeCircle');
    document.title = title;
  }, [location.pathname]);

  // This effect handles the crucial post-login redirect.
  // When the `user` object becomes available (meaning login was successful and context is updated)
  // and the user is still on the login page, we programmatically redirect them to the role-specific home.
  // IMPORTANT: Wait for appContext to load before computing the role, otherwise getUserRole()
  // returns 'alumni' (the fail-closed default) and all roles redirect to /alumni-dashboard.
  useEffect(() => {
    if (user && location.pathname === '/login' && appContext) {
      const homePath = getRoleHomePath(role || 'alumni');
      logger.info('User authenticated, redirect to role home', { homePath });
      navigate(homePath, { replace: true });
    }
  }, [user, profile, role, appContext, location.pathname, navigate]);

  // Simple logging of app state
  useEffect(() => {
    logger.info('App state changed');
  }, [loading, user, profile, role]);

  // Onboarding gating is handled by ProtectedRoute (role-aware check)
  // which redirects incomplete profiles to /onboarding wizard
  useEffect(() => {
    // No-op — gating is in ProtectedRoute
  }, []);

  // Scroll restoration on route change (ROUTE-006)
  useEffect(() => {
    window.scrollTo(0, 0);
  }, [location.pathname]);


  // Resolve effective role from canonical auth context; default to 'alumni' for safety
  const effectiveRole = role || 'alumni';
  const roleHomePath = getRoleHomePath(effectiveRole);

  // Check if user is rejected - if so, we'll only render the RejectionPage
  const { isRejected } = rejectionStatus;
  const showReadOnlyBanner = !loading && !!profile && isReadOnlyAccount;

  // Special handling for rejection page - no navigation, header or main app
  if (user && isRejected) {
    return (
      <PageSuspense>
      <Routes>
        <Route path="*" element={<Navigate to="/rejection" />} />
        <Route path="/rejection" element={<RejectionPage />} />
      </Routes>
      </PageSuspense>
    );
  }

  // If loading, show a minimal spinner and wait for auth to resolve
  if (loading) {
    return (
      <div className="min-h-screen bg-[#F8FAFC] flex items-center justify-center">
        <div className="flex flex-col items-center gap-4">
          <div className="spinner spinner-lg" aria-hidden="true" />
          <p className="text-sm text-gray-600 font-medium">Initializing...</p>
        </div>
      </div>
    );
  }

  // After loading, render routes based on user authentication
  // V3DashboardShell is now the global shell for ALL authenticated routes.
  // It renders the V3 sidebar + header + main content area.
  // The old Navigation sidebar and old Header are no longer used.

  return user ? (
    <>
      <V3DashboardShell>
        <Suspense fallback={null}><DevRoleSwitcher /></Suspense>
        <RoleplayBanner />
        {showReadOnlyBanner && !isBlocked && (
          <div className="mb-4 rounded-lg border border-slate-300 bg-slate-50 px-4 py-3 text-sm text-slate-800">
            Your account is currently in read-only mode. You can view your past activity but cannot perform new actions. Contact your administrator for more information.
          </div>
        )}
        <PageSuspense>
          <AuthenticatedRoutesTree roleHomePath={roleHomePath} />
        </PageSuspense>
      </V3DashboardShell>
    </>
  ) : (
    <PageSuspense>
      <PublicRoutes />
    </PageSuspense>
  );
}

function SupportWidgetGate() {
  return <SupportWidget />;
}

function App() {
  return (
    <Router>
      <MobileNavProvider>
      <MuiThemeProvider theme={forgeCircleTheme}>
        <QueryClientProvider client={queryClient}>
          <AuthProvider>
            <TenantProvider>
              <RealtimeProvider>
                <NotificationProvider>
                  <RoleplayProvider>
                    <ViewAsRoleProvider>
                    <ThemeProvider>
                      <AuthListener />
                      <SessionExpiryWatcher />
                      <ViewAsRoleBanner />
                      <ErrorBoundary>
                        <AppContent />
                      </ErrorBoundary>
                    <div
                      className="fixed bottom-4 right-4 z-[var(--fc-layer-popover)] flex items-end gap-2"
                      aria-label="Floating actions"
                      role="region"
                    >
                      <Suspense fallback={null}><SupportWidgetGate /></Suspense>
                    </div>
                    <Suspense fallback={null}><CookieConsentBanner /></Suspense>
                    <Suspense fallback={null}><PWAMetaManager /></Suspense>
                    <Suspense fallback={null}><PWAInstallPrompt /></Suspense>
                    <Toaster
                    position="top-right"
                    ariaLive="polite"
                    toastOptions={{
                      duration: 4000,
                      style: {
                        background: 'var(--fc-surface)',
                        color: 'var(--fc-text-heading)',
                      },
                      success: {
                        style: {
                          background: '#f1f5f9',
                          border: '1px solid #e2e8f0',
                        },
                      },
                      error: {
                        style: {
                          background: '#f1f5f9',
                          border: '1px solid #e2e8f0',
                        },
                        duration: 5000,
                      },
                    }}
                  />
                  </ThemeProvider>
                  </ViewAsRoleProvider>
                </RoleplayProvider>
              </NotificationProvider>
            </RealtimeProvider>
            </TenantProvider>
          </AuthProvider>
        </QueryClientProvider>
      </MuiThemeProvider>
      </MobileNavProvider>
    </Router>
  );
}

export default App;

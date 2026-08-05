import React, { useEffect } from 'react';
import { useLocation } from 'react-router-dom';
import V3Sidebar from './V3Sidebar';
import Header from './Header';
import BlockedUserBanner from '../common/BlockedUserBanner';
import WarningBanner from '../common/WarningBanner';
import HelpCenter from '../common/HelpCenter';
import { ErrorBoundary } from '../shared/ErrorBoundary';
import { TenantProvider, useTenant } from '../../contexts/TenantContext';
import { useAuth } from '../../contexts/AuthContext';
import { PLATFORM_ROLES } from '../../utils/roleLabels';
import './v3-dashboard-shell.css';

/**
 * V3DashboardShell — Full-page layout for the V3 dashboard era.
 *
 * CSS Grid layout:
 *   ┌──────────┬──────────────────────────────┐
 *   │          │  Header (right column only)   │
 *   │  Sidebar ├──────────────────────────────┤
 *   │  (full   │                               │
 *   │  height) │  Main content                 │
 *   │          │                               │
 *   └──────────┴──────────────────────────────┘
 *
 * The sidebar spans the full viewport height on the left.
 * The header occupies only the right column.
 * A curved intersection is formed at the sidebar/header/content junction.
 *
 * Gate 2: TenantProvider wraps the shell so V3Sidebar and downstream
 * components can consume the resolved tenant from membership.
 */
export default function V3DashboardShell({ children }) {
  return (
    <TenantProvider>
      <V3DashboardShellInner>{children}</V3DashboardShellInner>
    </TenantProvider>
  );
}

function V3DashboardShellInner({ children }) {
  const headerUser = null; // Header resolves user from AuthContext internally
  const { tenant, resolutionState, resolutionError, isLoading: tenantLoading } = useTenant();
  const { userRole } = useAuth();
  const location = useLocation();

  // Move focus to main content on route change (WCAG 2.4.3 — focus order)
  useEffect(() => {
    const main = document.getElementById('main-content');
    if (main) {
      main.focus();
      main.scrollIntoView({ block: 'start' });
    }
  }, [location.pathname]);

  // Platform roles legitimately have no tenant — don't show error states for them.
  // Only tenant roles (alumni, student, employer, admin, institute_owner, etc.)
  // should see the no-membership / error banners.
  const isPlatformRole = PLATFORM_ROLES.includes(userRole);
  const showTenantError = !isPlatformRole && (resolutionState === 'error' || resolutionState === 'no_membership');

  const handleSkip = (e) => {
    e.preventDefault();
    const main = document.getElementById('main-content');
    if (main) {
      main.focus();
      main.scrollIntoView();
    }
  };

  // Monochrome design system: all roles use the locked slate palette.
  // Tenant brand color injection is disabled — the system is monochrome
  // across platform and tenant roles for visual consistency.
  const brandStyle = undefined;

  return (
    <div className="v3-dashboard-shell" style={brandStyle}>
      {/* Skip-to-content link for keyboard users (FC-007 P2 fix) */}
      <a
        href="#main-content"
        onClick={handleSkip}
        className="v3-skip-link"
        aria-label="Skip to main content"
      >
        Skip to main content
      </a>

      {/* Left column: sidebar spanning full height */}
      <V3Sidebar />

      {/* Right column: header + main content */}
      <div className="v3-dashboard-right">
        <aside className="v3-dashboard-banners" aria-label="System banners and alerts">
          <BlockedUserBanner />
          <WarningBanner />
          {showTenantError && (
            <div
              role="alert"
              className="rounded-md border border-slate-300 bg-slate-50 px-4 py-3 text-sm text-slate-800"
              data-testid="tenant-resolution-error"
            >
              {resolutionState === 'no_membership' ? (
                <>
                  <strong>No institution membership.</strong> You are not currently a member of any institution.
                  Contact your institution administrator or platform support if you believe this is an error.
                </>
              ) : (
                <>
                  <strong>Could not load your institution.</strong>{' '}
                  {resolutionError || 'An unexpected error occurred while resolving your institution context.'}
                  {' '}
                  <button
                    onClick={() => window.location.reload()}
                    className="font-medium text-slate-900 underline hover:no-underline"
                  >
                    Retry
                  </button>
                </>
              )}
            </div>
          )}
        </aside>
        <Header user={headerUser} />
        <main
          id="main-content"
          className="v3-dashboard-main"
          aria-label="Main content"
          tabIndex={-1}
        >
          {children}
        </main>
      </div>

      {/* In-app help widget — appears on all authenticated pages */}
      <aside aria-label="Help center">
        <ErrorBoundary><HelpCenter /></ErrorBoundary>
      </aside>
    </div>
  );
}

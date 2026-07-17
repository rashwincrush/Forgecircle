import React from 'react';
import V3Sidebar from './V3Sidebar';
import Header from './Header';
import BlockedUserBanner from '../common/BlockedUserBanner';
import WarningBanner from '../common/WarningBanner';
import { TenantProvider, useTenant } from '../../contexts/TenantContext';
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
  const { tenant } = useTenant();

  const handleSkip = (e) => {
    e.preventDefault();
    const main = document.getElementById('main-content');
    if (main) {
      main.focus();
      main.scrollIntoView();
    }
  };

  // Gate 2: inject tenant brand color into the dashboard subtree.
  // Fallback to the locked monochrome system when no tenant color is set.
  const brandStyle = React.useMemo(() => {
    const color = tenant?.primary_color;
    if (!color) return undefined;
    return {
      '--fc-primary': color,
      '--fc-primary-text': color,
      // Modern-browser color interpolation for derived tones
      '--fc-primary-hover': `color-mix(in srgb, ${color} 80%, black)`,
      '--fc-primary-soft': `color-mix(in srgb, ${color} 10%, transparent)`,
    };
  }, [tenant?.primary_color]);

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
        <div className="v3-dashboard-banners">
          <BlockedUserBanner />
          <WarningBanner />
        </div>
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
    </div>
  );
}

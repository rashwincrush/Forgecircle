import React from 'react';
import V3Sidebar from './V3Sidebar';
import Header from './Header';
import BlockedUserBanner from '../common/BlockedUserBanner';
import WarningBanner from '../common/WarningBanner';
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
 */
export default function V3DashboardShell({ children }) {
  const headerUser = null; // Header resolves user from AuthContext internally

  const handleSkip = (e) => {
    e.preventDefault();
    const main = document.getElementById('main-content');
    if (main) {
      main.focus();
      main.scrollIntoView();
    }
  };

  return (
    <div className="v3-dashboard-shell">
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

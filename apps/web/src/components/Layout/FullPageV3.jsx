import React from 'react';

/**
 * FullPageV3 — wrapper for V3 dashboard pages that take over the entire screen.
 *
 * Hides the global Navigation + Header shell so the V3 floating sidebar can be
 * the only chrome on the page. This is intended for the new V3 dashboard routes
 * (e.g. /alumni-dashboard-v3) that ship their own sidebar, header, and content.
 */
export default function FullPageV3({ children }) {
  return (
    <div className="fixed inset-0 z-[60] bg-[var(--fc-bg)]">
      {children}
    </div>
  );
}

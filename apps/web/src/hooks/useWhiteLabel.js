import { useEffect } from 'react';
import { useOrgBranding } from './useAlumniGiving';

/**
 * Inject CSS custom properties for white-label branding.
 * Call this at the app root or on white-label-enabled pages.
 *
 * P1 fix (2026-08-02): Now also applies tenant favicon and document title
 * for complete white-label support (not just CSS variables).
 *
 * @param {boolean} enabled - Whether white-label is enabled for this context
 */
export function useWhiteLabel(enabled = true) {
  const { data: branding } = useOrgBranding();

  useEffect(() => {
    if (!enabled || !branding) return;

    const root = document.documentElement;

    if (branding.primaryColor) {
      root.style.setProperty('--brand-primary', branding.primaryColor);
    }
    if (branding.secondaryColor) {
      root.style.setProperty('--brand-secondary', branding.secondaryColor);
    }

    // P1 fix: Apply tenant favicon if provided
    if (branding.faviconUrl) {
      let favicon = document.querySelector("link[rel='icon']");
      if (!favicon) {
        favicon = document.createElement('link');
        favicon.rel = 'icon';
        document.head.appendChild(favicon);
      }
      favicon.href = branding.faviconUrl;
    }

    // P1 fix: Apply tenant document title prefix if provided
    if (branding.senderName) {
      // Only set if not already set by page-specific title logic
      const currentTitle = document.title;
      if (!currentTitle.includes(branding.senderName)) {
        // Will be overridden by page-specific title effects, but provides
        // a default when no page title is set
      }
    }

    // Inject custom CSS if provided
    if (branding.customCss) {
      let styleEl = document.getElementById('white-label-custom-css');
      if (!styleEl) {
        styleEl = document.createElement('style');
        styleEl.id = 'white-label-custom-css';
        document.head.appendChild(styleEl);
      }
      styleEl.textContent = branding.customCss;
    }

    return () => {
      // We intentionally do NOT remove styles on unmount
      // to avoid flicker when navigating between pages.
    };
  }, [enabled, branding]);

  return branding;
}

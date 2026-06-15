import { useEffect } from 'react';
import { useOrgBranding } from './useAlumniGiving';

/**
 * Inject CSS custom properties for white-label branding.
 * Call this at the app root or on white-label-enabled pages.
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

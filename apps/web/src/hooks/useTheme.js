/**
 * useTheme — ForgeCircle V3 Theme Engine (LOCKED)
 *
 * The theme is permanently locked to Light mode + Pure Black (p1) accent.
 * The post-login ThemePickerWidget has been removed. All users see the same
 * professional monochromatic theme.
 *
 * This hook remains for backward compatibility — it still applies the
 * body.theme-accent-p1 class so the CSS variable system resolves correctly.
 * The ThemeProvider context is preserved so any legacy consumers don't crash.
 *
 * @returns { mode: 'light', accent: 'p1', isNight: false }
 */

import React, { createContext, useContext } from 'react';

const LOCKED_MODE = 'light';
const LOCKED_ACCENT = 'p1';

// Context preserved for backward compatibility (ThemePickerWidget removed)
export const ThemeContext = createContext(null);

/**
 * Apply the locked theme classes to document.body.
 * Called once on script load (before React mounts) to prevent FOUC.
 */
function applyLockedThemeClasses() {
  if (typeof document === 'undefined') return;
  const body = document.body;

  // Ensure the removed night theme cannot persist from older sessions.
  body.classList.remove('night');

  // Remove any stale accent classes, then apply the locked accent
  ['p1', 'p3', 'p6'].forEach(a => body.classList.remove(`theme-accent-${a}`));
  body.classList.add(`theme-accent-${LOCKED_ACCENT}`);
}

// Apply immediately on script load (prevents flash of unstyled content)
if (typeof document !== 'undefined') {
  applyLockedThemeClasses();
}

/**
 * useTheme — returns the locked theme state.
 * No setters, no toggles. The theme is fixed.
 */
export function useTheme() {
  return {
    mode: LOCKED_MODE,
    accent: LOCKED_ACCENT,
    isNight: false,
    // No-op setters preserved for backward compatibility
    setMode: () => {},
    toggleMode: () => {},
    setAccent: () => {},
  };
}

/**
 * Convenience hook for child components to access theme via context.
 * Preserved for backward compatibility.
 */
export function useThemeContext() {
  return useContext(ThemeContext);
}

/**
 * ThemeProvider — wraps the app and provides the locked theme via context.
 * Kept for backward compatibility; the theme is constant.
 */
export function ThemeProvider({ children }) {
  const theme = useTheme();
  return (
    <ThemeContext.Provider value={theme}>
      {children}
    </ThemeContext.Provider>
  );
}

export default useTheme;

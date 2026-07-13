/**
 * useTheme — ForgeCircle V3 Theme Engine
 *
 * Manages:
 *   - Mode: 'light' | 'night' (defaults to OS preference, persists to localStorage)
 *   - Accent: 'p1' | 'p3' | 'p6' (Pure Black, Linear Blue, Corporate Navy)
 *
 * Applies body classes:
 *   - body.night (night mode CSS variable overrides)
 *   - body.theme-accent-{p1|p3|p6} (accent color CSS variable overrides)
 *
 * CSS variables are defined in brand-tokens.css.
 * The hook only toggles body classes — all styling cascades via CSS.
 *
 * IMPORTANT: This hook must be called ONCE at the app root level (in AppContent)
 * so that body classes are applied immediately on mount, before any child
 * components render. The ThemePickerWidget reads the same state via a context.
 *
 * @returns { mode, accent, setMode, toggleMode, setAccent, isNight }
 */

import React, { useState, useEffect, useCallback, createContext, useContext } from 'react';

const STORAGE_KEY = 'fc_theme_v3';
const VALID_MODES = ['light', 'night'];
const VALID_ACCENTS = ['p1', 'p3', 'p6'];

// Context so ThemePickerWidget can access the theme without instantiating a second useTheme
export const ThemeContext = createContext(null);

/**
 * Detect OS/browser dark mode preference.
 * @returns {'light'|'night'}
 */
function detectSystemPreference() {
  if (typeof window === 'undefined' || !window.matchMedia) return 'light';
  return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'night' : 'light';
}

/**
 * Read saved theme from localStorage. Falls back to system preference.
 * @returns {{ mode: string, accent: string }}
 */
function readSavedTheme() {
  if (typeof window === 'undefined') {
    return { mode: 'light', accent: 'p1' };
  }
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) {
      return { mode: detectSystemPreference(), accent: 'p1' };
    }
    const parsed = JSON.parse(raw);
    const mode = VALID_MODES.includes(parsed.mode) ? parsed.mode : detectSystemPreference();
    const accent = VALID_ACCENTS.includes(parsed.accent) ? parsed.accent : 'p1';
    return { mode, accent };
  } catch {
    return { mode: detectSystemPreference(), accent: 'p1' };
  }
}

/**
 * Persist theme choice to localStorage.
 */
function saveTheme(mode, accent) {
  if (typeof window === 'undefined') return;
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify({ mode, accent }));
  } catch {
    // localStorage might be unavailable (private mode, etc.)
  }
}

/**
 * Apply theme classes to document.body.
 * Removes old accent classes, adds new ones.
 */
function applyThemeClasses(mode, accent) {
  if (typeof document === 'undefined') return;
  const body = document.body;

  // Mode class
  body.classList.toggle('night', mode === 'night');

  // Accent classes — remove all, add current
  VALID_ACCENTS.forEach(a => body.classList.remove(`theme-accent-${a}`));
  body.classList.add(`theme-accent-${accent}`);
}

/**
 * Apply theme immediately on script load (before React mounts).
 * This prevents a flash of unstyled content (FOUC) where the default
 * light theme shows briefly before the hook runs.
 */
if (typeof document !== 'undefined') {
  const initial = readSavedTheme();
  applyThemeClasses(initial.mode, initial.accent);
}

export function useTheme() {
  const [theme, setTheme] = useState(readSavedTheme);
  const { mode, accent } = theme;

  // Apply classes + save whenever theme changes
  useEffect(() => {
    applyThemeClasses(mode, accent);
    saveTheme(mode, accent);
  }, [mode, accent]);

  // Listen for OS preference changes (only if user hasn't manually overridden)
  useEffect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return;
    const mediaQuery = window.matchMedia('(prefers-color-scheme: dark)');

    const handleChange = (e) => {
      const hasSaved = localStorage.getItem(STORAGE_KEY);
      if (!hasSaved) {
        setTheme(prev => ({ ...prev, mode: e.matches ? 'night' : 'light' }));
      }
    };

    mediaQuery.addEventListener('change', handleChange);
    return () => mediaQuery.removeEventListener('change', handleChange);
  }, []);

  const setMode = useCallback((newMode) => {
    if (!VALID_MODES.includes(newMode)) return;
    setTheme(prev => ({ ...prev, mode: newMode }));
  }, []);

  const toggleMode = useCallback(() => {
    setTheme(prev => ({ ...prev, mode: prev.mode === 'night' ? 'light' : 'night' }));
  }, []);

  const setAccent = useCallback((newAccent) => {
    if (!VALID_ACCENTS.includes(newAccent)) return;
    setTheme(prev => ({ ...prev, accent: newAccent }));
  }, []);

  return {
    mode,
    accent,
    isNight: mode === 'night',
    setMode,
    toggleMode,
    setAccent,
  };
}

/**
 * Convenience hook for child components to access theme via context.
 * Used by ThemePickerWidget so it doesn't instantiate its own useTheme.
 */
export function useThemeContext() {
  return useContext(ThemeContext);
}

/**
 * ThemeProvider — wraps the app and provides theme state via context.
 * Call useTheme() ONCE here, then all children access it via useThemeContext().
 *
 * Usage in App.js:
 *   <ThemeProvider>
 *     <AppContent />
 *     <ThemePickerWidget />
 *   </ThemeProvider>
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

/**
 * ThemePickerWidget — ForgeCircle V3
 *
 * Always-visible compact widget in the bottom-right corner.
 * Sits next to the SupportWidget.
 *
 * GATED: Only shows for approved, authenticated users.
 * Unauthenticated, pending, or rejected users do NOT see this widget.
 *
 * Contains:
 *   - Light/Night toggle button (sun/moon icon, click to flip)
 *   - 3 accent color dots (Pure Black, Linear Blue, Corporate Navy)
 *
 * Uses useTheme hook for state management.
 * All styling cascades via CSS variables — no inline color logic.
 */

import React from 'react';
import { useThemeContext } from '../../hooks/useTheme';
import { useAuth } from '../../contexts/AuthContext';

const ACCENTS = [
  { id: 'p1', name: 'Pure Black',     hex: '#0f172a', nightHex: '#475569' },
  { id: 'p3', name: 'Linear Blue',    hex: '#5e6ad2', nightHex: '#818cf8' },
  { id: 'p6', name: 'Corporate Navy', hex: '#1e3a8a', nightHex: '#60a5fa' },
];

const ThemePickerWidget = () => {
  const theme = useThemeContext();
  const { user, isApproved } = useAuth();

  // Gate: only approved, authenticated users see the theme picker
  if (!user || !isApproved || !theme) return null;

  const { accent, isNight, toggleMode, setAccent } = theme;

  // Gate: only approved, authenticated users see the theme picker
  if (!user || !isApproved) return null;

  return (
    <div
      className="fc-theme-picker"
      role="toolbar"
      aria-label="Theme picker"
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: '6px',
        background: 'var(--fc-surface)',
        border: '1px solid var(--fc-border)',
        borderRadius: '999px',
        padding: '4px 6px',
        boxShadow: 'var(--fc-shadow-elevated)',
        transition: 'background 0.3s, border-color 0.3s',
      }}
    >
      {/* Light / Night Toggle */}
      <button
        onClick={toggleMode}
        aria-label={isNight ? 'Switch to light mode' : 'Switch to night mode'}
        title={isNight ? 'Light mode' : 'Night mode'}
        style={{
          width: '26px',
          height: '26px',
          border: 'none',
          borderRadius: '50%',
          background: isNight ? 'rgba(255,255,255,0.08)' : 'rgba(0,0,0,0.04)',
          cursor: 'pointer',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          fontSize: '13px',
          transition: 'background 0.2s',
          flexShrink: 0,
        }}
      >
        {isNight ? '\u{1F319}' : '\u2600\uFE0F'}
      </button>

      {/* Divider */}
      <div
        style={{
          width: '1px',
          height: '16px',
          background: 'var(--fc-border)',
          flexShrink: 0,
        }}
      />

      {/* Accent Color Dots */}
      {ACCENTS.map((a) => {
        const isActive = accent === a.id;
        const dotColor = isNight ? a.nightHex : a.hex;
        return (
          <button
            key={a.id}
            onClick={() => setAccent(a.id)}
            aria-label={`${a.name} accent`}
            title={a.name}
            style={{
              width: isActive ? '18px' : '14px',
              height: isActive ? '18px' : '14px',
              border: isActive ? '2px solid var(--fc-surface)' : 'none',
              borderRadius: '50%',
              background: dotColor,
              cursor: 'pointer',
              transition: 'all 0.2s',
              flexShrink: 0,
              boxShadow: isActive
                ? `0 0 0 2px ${dotColor}`
                : 'none',
            }}
          />
        );
      })}
    </div>
  );
};

export default ThemePickerWidget;

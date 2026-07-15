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

import React, { useEffect, useRef, useState } from 'react';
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
  const [isOpen, setIsOpen] = useState(false);
  const pickerRef = useRef(null);

  useEffect(() => {
    if (!isOpen) return undefined;

    const handlePointerDown = (event) => {
      if (pickerRef.current && !pickerRef.current.contains(event.target)) {
        setIsOpen(false);
      }
    };
    const handleKeyDown = (event) => {
      if (event.key === 'Escape') setIsOpen(false);
    };

    document.addEventListener('pointerdown', handlePointerDown);
    document.addEventListener('keydown', handleKeyDown);
    return () => {
      document.removeEventListener('pointerdown', handlePointerDown);
      document.removeEventListener('keydown', handleKeyDown);
    };
  }, [isOpen]);

  // Gate: only approved, authenticated users see the theme picker
  if (!user || !isApproved || !theme) return null;

  const { accent, isNight, toggleMode, setAccent } = theme;

  return (
    <div
      ref={pickerRef}
      className="fc-theme-picker"
      style={{
        position: 'relative',
        display: 'flex',
        alignItems: 'flex-end',
      }}
    >
      <button
        type="button"
        onClick={() => setIsOpen((prev) => !prev)}
        aria-label="Open theme picker"
        aria-expanded={isOpen}
        aria-controls="fc-theme-picker-panel"
        title="Theme picker"
        style={{
          width: '42px',
          height: '42px',
          border: '1px solid var(--fc-border)',
          borderRadius: '50%',
          background: 'var(--fc-surface)',
          color: 'var(--fc-text-heading)',
          cursor: 'pointer',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          boxShadow: 'var(--fc-shadow-elevated)',
          transition: 'background 0.2s, border-color 0.2s, transform 0.2s',
          transform: isOpen ? 'rotate(12deg)' : 'none',
        }}
      >
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" aria-hidden="true">
          <path d="M12 3a9 9 0 1 0 0 18h1.5a2 2 0 0 0 0-4H12a2 2 0 0 1 0-4h5.5A3.5 3.5 0 0 0 21 9.5C19.8 5.7 16.2 3 12 3Z" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
          <circle cx="7.5" cy="10" r="1" fill="currentColor" />
          <circle cx="10" cy="6.5" r="1" fill="currentColor" />
          <circle cx="15" cy="6.5" r="1" fill="currentColor" />
        </svg>
      </button>

      {isOpen && (
        <div
          id="fc-theme-picker-panel"
          role="toolbar"
          aria-label="Theme picker"
          style={{
            position: 'absolute',
            right: 0,
            bottom: 'calc(100% + 10px)',
            display: 'flex',
            alignItems: 'center',
            gap: '6px',
            background: 'var(--fc-surface)',
            border: '1px solid var(--fc-border)',
            borderRadius: '999px',
            padding: '4px 6px',
            boxShadow: 'var(--fc-shadow-elevated)',
            whiteSpace: 'nowrap',
          }}
        >
          {/* Light / Night Toggle */}
          <button
            type="button"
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
              flexShrink: 0,
            }}
          >
            {isNight ? '\u{1F319}' : '\u2600\uFE0F'}
          </button>

          <div style={{ width: '1px', height: '16px', background: 'var(--fc-border)', flexShrink: 0 }} />

          {ACCENTS.map((a) => {
            const isActive = accent === a.id;
            const dotColor = isNight ? a.nightHex : a.hex;
            return (
              <button
                type="button"
                key={a.id}
                onClick={() => setAccent(a.id)}
                aria-label={`${a.name} accent`}
                aria-pressed={isActive}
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
                  boxShadow: isActive ? `0 0 0 2px ${dotColor}` : 'none',
                }}
              />
            );
          })}
        </div>
      )}
    </div>
  );
};

export default ThemePickerWidget;

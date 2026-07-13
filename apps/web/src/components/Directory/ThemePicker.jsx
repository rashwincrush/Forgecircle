import React, { useState, useEffect, useCallback } from 'react';

/**
 * ThemePicker — Live color palette previewer for the Directory page.
 *
 * Shows 5 curated 2-3 color palettes as floating swatches.
 * Clicking a palette injects CSS custom properties into :root,
 * instantly recoloring all directory components.
 *
 * The picker stores the selection in localStorage so the user
 * can browse the dashboard, navigate around, and the palette persists.
 *
 * This is a DEV/PREVIEW tool — once the user picks a final palette,
 * the values get hardcoded into the components and this picker gets removed.
 */

const PALETTES = [
  {
    id: 'indigo-clean',
    name: 'Indigo Clean',
    description: 'Deep indigo primary, soft white surfaces, cool gray borders',
    colors: {
      '--fc-primary': '#4F46E5',      // indigo-600
      '--fc-primary-hover': '#4338CA', // indigo-700
      '--fc-primary-light': '#EEF2FF', // indigo-50
      '--fc-primary-text': '#3730A3',  // indigo-800
      '--fc-accent': '#6366F1',       // indigo-500
      '--fc-accent-light': '#E0E7FF', // indigo-100
      '--fc-surface': '#FFFFFF',
      '--fc-surface-elevated': '#FAFAFA',
      '--fc-border': '#E5E7EB',       // gray-200
      '--fc-border-strong': '#D1D5DB', // gray-300
      '--fc-text-primary': '#111827',  // gray-900
      '--fc-text-secondary': '#6B7280', // gray-500
      '--fc-text-muted': '#9CA3AF',    // gray-400
      '--fc-bg': '#F9FAFB',           // gray-50
      '--fc-success': '#4F46E5',      // same as primary
      '--fc-success-light': '#EEF2FF',
      '--fc-warning': '#6B7280',      // gray for pending
      '--fc-warning-light': '#F3F4F6',
      '--fc-danger': '#DC2626',       // red-600 (kept for decline only)
      '--fc-danger-light': '#FEF2F2',
      '--fc-avatar-bg': '#059669',    // purple initials avatar (consistent across all themes)
    },
    swatches: ['#4F46E5', '#EEF2FF', '#111827', '#F9FAFB'],
  },
  {
    id: 'ocean-blue',
    name: 'Ocean Blue',
    description: 'Confident blue primary, crisp white, slate borders. Stripe-inspired.',
    colors: {
      '--fc-primary': '#2563EB',      // blue-600
      '--fc-primary-hover': '#1D4ED8', // blue-700
      '--fc-primary-light': '#EFF6FF', // blue-50
      '--fc-primary-text': '#1E40AF',  // blue-800
      '--fc-accent': '#3B82F6',       // blue-500
      '--fc-accent-light': '#DBEAFE', // blue-100
      '--fc-surface': '#FFFFFF',
      '--fc-surface-elevated': '#F8FAFC',
      '--fc-border': '#E2E8F0',       // slate-200
      '--fc-border-strong': '#CBD5E1', // slate-300
      '--fc-text-primary': '#0F172A',  // slate-900
      '--fc-text-secondary': '#64748B', // slate-500
      '--fc-text-muted': '#94A3B8',    // slate-400
      '--fc-bg': '#F8FAFC',           // slate-50
      '--fc-success': '#2563EB',
      '--fc-success-light': '#EFF6FF',
      '--fc-warning': '#64748B',
      '--fc-warning-light': '#F1F5F9',
      '--fc-danger': '#DC2626',
      '--fc-danger-light': '#FEF2F2',
      '--fc-avatar-bg': '#059669',    // purple initials avatar (consistent across all themes)
    },
    swatches: ['#2563EB', '#EFF6FF', '#0F172A', '#F8FAFC'],
  },
  {
    id: 'teal-fresh',
    name: 'Teal Fresh',
    description: 'Vibrant teal primary, warm white, neutral borders. Your brand color, refined.',
    colors: {
      '--fc-primary': '#0D9488',      // teal-600
      '--fc-primary-hover': '#0F766E', // teal-700
      '--fc-primary-light': '#F0FDFA', // teal-50
      '--fc-primary-text': '#115E59',  // teal-800
      '--fc-accent': '#14B8A6',       // teal-500
      '--fc-accent-light': '#CCFBF1', // teal-100
      '--fc-surface': '#FFFFFF',
      '--fc-surface-elevated': '#FAFAF9',
      '--fc-border': '#E7E5E4',       // stone-200
      '--fc-border-strong': '#D6D3D1', // stone-300
      '--fc-text-primary': '#1C1917',  // stone-900
      '--fc-text-secondary': '#78716C', // stone-500
      '--fc-text-muted': '#A8A29E',    // stone-400
      '--fc-bg': '#FAFAF9',           // stone-50
      '--fc-success': '#0D9488',
      '--fc-success-light': '#F0FDFA',
      '--fc-warning': '#78716C',
      '--fc-warning-light': '#F5F5F4',
      '--fc-danger': '#DC2626',
      '--fc-danger-light': '#FEF2F2',
      '--fc-avatar-bg': '#059669',    // purple initials avatar (consistent across all themes)
    },
    swatches: ['#0D9488', '#F0FDFA', '#1C1917', '#FAFAF9'],
  },
  {
    id: 'violet-warm',
    name: 'Violet Warm',
    description: 'Rich violet primary, warm stone neutrals. Distinctive and premium.',
    colors: {
      '--fc-primary': '#7C3AED',      // violet-600
      '--fc-primary-hover': '#6D28D9', // violet-700
      '--fc-primary-light': '#F5F3FF', // violet-50
      '--fc-primary-text': '#5B21B6',  // violet-800
      '--fc-accent': '#8B5CF6',       // violet-500
      '--fc-accent-light': '#EDE9FE', // violet-100
      '--fc-surface': '#FFFFFF',
      '--fc-surface-elevated': '#FAFAF9',
      '--fc-border': '#E7E5E4',       // stone-200
      '--fc-border-strong': '#D6D3D1', // stone-300
      '--fc-text-primary': '#1C1917',  // stone-900
      '--fc-text-secondary': '#78716C', // stone-500
      '--fc-text-muted': '#A8A29E',    // stone-400
      '--fc-bg': '#FAFAF9',           // stone-50
      '--fc-success': '#7C3AED',
      '--fc-success-light': '#F5F3FF',
      '--fc-warning': '#78716C',
      '--fc-warning-light': '#F5F5F4',
      '--fc-danger': '#DC2626',
      '--fc-danger-light': '#FEF2F2',
      '--fc-avatar-bg': '#059669',    // purple initials avatar (consistent across all themes)
    },
    swatches: ['#7C3AED', '#F5F3FF', '#1C1917', '#FAFAF9'],
  },
  {
    id: 'emerald-bold',
    name: 'Emerald Bold',
    description: 'Confident emerald primary, clean white, cool gray. Fresh and trustworthy.',
    colors: {
      '--fc-primary': '#059669',      // emerald-600
      '--fc-primary-hover': '#047857', // emerald-700
      '--fc-primary-light': '#ECFDF5', // emerald-50
      '--fc-primary-text': '#065F46',  // emerald-800
      '--fc-accent': '#10B981',       // emerald-500
      '--fc-accent-light': '#D1FAE5', // emerald-100
      '--fc-surface': '#FFFFFF',
      '--fc-surface-elevated': '#FAFAFA',
      '--fc-border': '#E5E7EB',       // gray-200
      '--fc-border-strong': '#D1D5DB', // gray-300
      '--fc-text-primary': '#111827',  // gray-900
      '--fc-text-secondary': '#6B7280', // gray-500
      '--fc-text-muted': '#9CA3AF',    // gray-400
      '--fc-bg': '#F9FAFB',           // gray-50
      '--fc-success': '#059669',
      '--fc-success-light': '#ECFDF5',
      '--fc-warning': '#6B7280',
      '--fc-warning-light': '#F3F4F6',
      '--fc-danger': '#DC2626',
      '--fc-danger-light': '#FEF2F2',
      '--fc-avatar-bg': '#059669',    // purple initials avatar (consistent across all themes)
    },
    swatches: ['#059669', '#ECFDF5', '#111827', '#F9FAFB'],
  },
  {
    id: 'mint-premium',
    name: 'Mint Premium',
    description: 'Sophisticated mint #55B5A6 primary, soft warm neutrals, purple avatar accent. Clean and vibrant.',
    colors: {
      '--fc-primary': '#55B5A6',      // mint teal
      '--fc-primary-hover': '#4A9E90', // slightly darker
      '--fc-primary-light': '#EFF8F6', // very light mint
      '--fc-primary-text': '#3D8B7E',  // dark mint for text
      '--fc-accent': '#55B5A6',
      '--fc-accent-light': '#DBEEEA',
      '--fc-surface': '#FFFFFF',
      '--fc-surface-elevated': '#FAFBFB',
      '--fc-border': '#E8EDEC',       // soft neutral border
      '--fc-border-strong': '#D1D6D5',
      '--fc-text-primary': '#1A1D1C',  // near-black
      '--fc-text-secondary': '#6B7370',
      '--fc-text-muted': '#9CA3A0',
      '--fc-bg': '#F7F9F8',           // warm off-white
      '--fc-success': '#55B5A6',
      '--fc-success-light': '#EFF8F6',
      '--fc-warning': '#6B7370',
      '--fc-warning-light': '#F1F4F3',
      '--fc-danger': '#DC2626',
      '--fc-danger-light': '#FEF2F2',
      '--fc-avatar-bg': '#059669',    // purple initials avatar
    },
    swatches: ['#55B5A6', '#059669', '#1A1D1C', '#F7F9F8'],
  },
];

const STORAGE_KEY = 'fc-theme-preview';

/**
 * Apply a palette's CSS variables to :root.
 * Also injects a <style> tag that maps the variables to
 * the Tailwind utility classes used by directory components,
 * so the recoloring works without modifying any component files.
 */
function applyPalette(palette) {
  if (!palette) return;

  const root = document.documentElement;

  // Set CSS custom properties
  Object.entries(palette.colors).forEach(([key, value]) => {
    root.style.setProperty(key, value);
  });

  // Inject override styles that map CSS vars to the actual classes used
  const styleId = 'fc-theme-picker-overrides';
  let styleEl = document.getElementById(styleId);
  if (!styleEl) {
    styleEl = document.createElement('style');
    styleEl.id = styleId;
    document.head.appendChild(styleEl);
  }

  // These overrides target the specific Tailwind classes used in
  // DirectoryPage, PenpotDirectoryCard, DirectoryMetricCards, DirectoryFilterPanel
  // and remap them to use our CSS variables.
  styleEl.textContent = `
    /* ====== Theme Picker Live Overrides ====== */

    /* Backgrounds */
    .fc-themed-bg { background-color: var(--fc-bg) !important; }
    .fc-themed-surface { background-color: var(--fc-surface) !important; }

    /* Primary buttons (Connect, Message, Accept, Show results) */
    .fc-themed-page [data-testid="card-action-connect"],
    .fc-themed-page [data-testid="card-action-message"],
    .fc-themed-page [data-testid="card-action-accept"],
    .fc-themed-page [data-testid="card-action-cancel"],
    .fc-themed-page [data-testid="filter-apply"],
    .fc-themed-page .fc-btn-primary {
      background-color: var(--fc-primary) !important;
      color: #FFFFFF !important;
      border-color: var(--fc-primary) !important;
    }
    .fc-themed-page [data-testid="card-action-connect"]:hover,
    .fc-themed-page [data-testid="card-action-message"]:hover,
    .fc-themed-page [data-testid="card-action-accept"]:hover,
    .fc-themed-page [data-testid="card-action-cancel"]:hover,
    .fc-themed-page [data-testid="filter-apply"]:hover,
    .fc-themed-page .fc-btn-primary:hover {
      background-color: var(--fc-primary-hover) !important;
      border-color: var(--fc-primary-hover) !important;
    }

    /* Secondary buttons (View profile, Decline) */
    .fc-themed-page [data-testid="card-action-view"],
    .fc-themed-page [data-testid="card-action-decline"] {
      background-color: var(--fc-surface) !important;
      color: var(--fc-text-primary) !important;
      border-color: var(--fc-border) !important;
    }
    .fc-themed-page [data-testid="card-action-view"]:hover,
    .fc-themed-page [data-testid="card-action-decline"]:hover {
      background-color: var(--fc-surface-elevated) !important;
      border-color: var(--fc-border-strong) !important;
    }

    /* Card accent bar — use primary color */
    .fc-themed-page [data-testid="directory-card"] > div:first-child {
      background-color: var(--fc-primary) !important;
    }

    /* Card border + hover */
    .fc-themed-page [data-testid="directory-card"] {
      border-color: var(--fc-border) !important;
      background-color: var(--fc-surface) !important;
    }
    .fc-themed-page [data-testid="directory-card"]:hover {
      border-color: var(--fc-border-strong) !important;
    }

    /* State pills */
    .fc-themed-page [data-testid="card-state-pill"] {
      background-color: var(--fc-primary-light) !important;
      color: var(--fc-primary-text) !important;
    }

    /* Verified badge */
    .fc-themed-page [data-testid="directory-card"] .inline-flex.items-center.gap-1.rounded-md[class*="bg-neutral-900"],
    .fc-themed-page [data-testid="directory-card"] .inline-flex.items-center.gap-1.rounded-full[class*="bg-teal-50"] {
      background-color: var(--fc-primary) !important;
      color: #FFFFFF !important;
    }

    /* Metric cards */
    .fc-themed-page [data-testid^="directory-metric-"]:not([data-testid*="-value"]) {
      border-color: var(--fc-border) !important;
      background-color: var(--fc-surface) !important;
    }
    .fc-themed-page [data-testid^="directory-metric-"]:not([data-testid*="-value"]):hover {
      border-color: var(--fc-border-strong) !important;
    }

    /* Filter panel */
    .fc-themed-page [data-testid="directory-filters-panel"] {
      border-color: var(--fc-border) !important;
      background-color: var(--fc-surface) !important;
    }
    .fc-themed-page [data-testid="filter-clear-all"] {
      color: var(--fc-primary) !important;
    }
    .fc-themed-page [data-testid="filter-mentors-only"][aria-checked="true"] {
      background-color: var(--fc-primary) !important;
    }
    .fc-themed-page [data-testid="directory-filters-panel"] input[type="checkbox"]:checked {
      accent-color: var(--fc-primary) !important;
    }

    /* Search input focus */
    .fc-themed-page [data-testid="directory-search-input"]:focus {
      border-color: var(--fc-primary) !important;
      box-shadow: 0 0 0 2px var(--fc-primary-light) !important;
    }

    /* Sort dropdown focus */
    .fc-themed-page [data-testid="directory-sort-dropdown"]:focus {
      border-color: var(--fc-primary) !important;
    }

    /* Grid/List toggle active state */
    .fc-themed-page [data-testid="view-mode-grid"][aria-pressed="true"],
    .fc-themed-page [data-testid="view-mode-list"][aria-pressed="true"] {
      background-color: var(--fc-primary) !important;
      color: #FFFFFF !important;
      border-color: var(--fc-primary) !important;
    }

    /* Active filter chips */
    .fc-themed-page [data-testid="active-filter-chips"] span[class*="border"] {
      border-color: var(--fc-primary-light) !important;
      background-color: var(--fc-primary-light) !important;
      color: var(--fc-primary-text) !important;
    }

    /* Header accent label */
    .fc-themed-page [data-testid="directory-header"] .text-teal-600,
    .fc-themed-page [data-testid="directory-header"] .text-neutral-600[class*="uppercase"] {
      color: var(--fc-primary) !important;
    }

    /* Header pills */
    .fc-themed-page [data-testid="directory-header"] .inline-flex.items-center.rounded-full[class*="border-teal"] {
      border-color: var(--fc-primary-light) !important;
      background-color: var(--fc-primary-light) !important;
      color: var(--fc-primary-text) !important;
    }
    .fc-themed-page [data-testid="directory-header"] .inline-flex.items-center.rounded-full[class*="border-sky"] {
      border-color: var(--fc-border) !important;
      background-color: var(--fc-surface-elevated) !important;
      color: var(--fc-text-secondary) !important;
    }
    .fc-themed-page [data-testid="directory-header"] .inline-flex.items-center.rounded-full[class*="border-amber"] {
      border-color: var(--fc-border) !important;
      background-color: var(--fc-surface-elevated) !important;
      color: var(--fc-text-secondary) !important;
    }

    /* Pagination active text */
    .fc-themed-page [data-testid="pagination-page-info"] .font-bold {
      color: var(--fc-primary) !important;
    }

    /* Chip colors in cards — role chip gets primary, others get neutral */
    .fc-themed-page [data-testid="directory-card"] .chip[class*="bg-neutral-900"] {
      background-color: var(--fc-primary) !important;
      color: #FFFFFF !important;
    }
    .fc-themed-page [data-testid="directory-card"] .chip[class*="bg-neutral-100"] {
      background-color: var(--fc-surface-elevated) !important;
      color: var(--fc-text-secondary) !important;
    }
    .fc-themed-page [data-testid="directory-card"] .chip[class*="bg-neutral-50"] {
      background-color: var(--fc-bg) !important;
      color: var(--fc-text-secondary) !important;
    }

    /* Avatar fallback circles — use the dedicated avatar color (purple #059669) */
    .fc-themed-page [data-testid="directory-card"] .rounded-full[class*="bg-neutral-"],
    .fc-themed-page [data-testid="directory-card"] .rounded-full[class*="bg-zinc-"],
    .fc-themed-page [data-testid="directory-card"] .rounded-full[class*="bg-stone-"] {
      background-color: var(--fc-avatar-bg, #059669) !important;
    }
    /* Also target the inline-style avatar (fallback when no photo) */
    .fc-themed-page [data-testid="directory-card"] [style*="border-radius: 9999px"][style*="059669"] {
      background-color: var(--fc-avatar-bg, #059669) !important;
    }

    /* Page background */
    .fc-themed-page {
      background-color: var(--fc-bg) !important;
    }

    /* Empty state CTA */
    .fc-themed-page [data-testid="directory-empty-state"] button[class*="bg-teal"],
    .fc-themed-page [data-testid="directory-empty-state"] button[class*="bg-neutral-900"] {
      background-color: var(--fc-primary) !important;
      color: #FFFFFF !important;
    }
  `;

  // Add the fc-themed-page class to the main content area
  const main = document.querySelector('main, [class*="app-v2-main"]');
  if (main) {
    main.classList.add('fc-themed-page');
  }
}

function removePalette() {
  const root = document.documentElement;
  // Remove all fc- custom properties
  PALETTES.forEach(palette => {
    Object.keys(palette.colors).forEach(key => {
      root.style.removeProperty(key);
    });
  });
  // Remove override styles
  const styleEl = document.getElementById('fc-theme-picker-overrides');
  if (styleEl) styleEl.remove();
  // Remove themed class
  const main = document.querySelector('main, [class*="app-v2-main"]');
  if (main) main.classList.remove('fc-themed-page');
}

/**
 * ThemePicker — floating UI for selecting palettes.
 */
export default function ThemePicker() {
  const [activeId, setActiveId] = useState(null);
  const [isOpen, setIsOpen] = useState(true);

  // Load saved selection on mount
  useEffect(() => {
    const saved = localStorage.getItem(STORAGE_KEY);
    if (saved) {
      const palette = PALETTES.find(p => p.id === saved);
      if (palette) {
        setActiveId(saved);
        applyPalette(palette);
      }
    }
  }, []);

  // Re-apply when navigating (SPA route changes may re-render main)
  useEffect(() => {
    if (activeId) {
      const palette = PALETTES.find(p => p.id === activeId);
      // Small delay to ensure DOM is ready
      const timer = setTimeout(() => applyPalette(palette), 100);
      return () => clearTimeout(timer);
    }
  }, [activeId]);

  const handleSelect = useCallback((palette) => {
    setActiveId(palette.id);
    applyPalette(palette);
    localStorage.setItem(STORAGE_KEY, palette.id);
  }, []);

  const handleReset = useCallback(() => {
    setActiveId(null);
    removePalette();
    localStorage.removeItem(STORAGE_KEY);
  }, []);

  return (
    <div
      style={{
        position: 'fixed',
        bottom: '20px',
        right: '20px',
        zIndex: 9999,
        fontFamily: '-apple-system, "system-ui", "Segoe UI", Roboto, sans-serif',
      }}
    >
      {/* Collapsed toggle button */}
      {!isOpen && (
        <button
          onClick={() => setIsOpen(true)}
          style={{
            width: '48px',
            height: '48px',
            borderRadius: '12px',
            border: '1px solid #E5E7EB',
            background: '#FFFFFF',
            boxShadow: '0 4px 12px rgba(0,0,0,0.08)',
            cursor: 'pointer',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            fontSize: '20px',
          }}
          aria-label="Open theme picker"
          title="Open theme picker"
        >
          🎨
        </button>
      )}

      {/* Expanded panel */}
      {isOpen && (
        <div
          style={{
            width: '320px',
            borderRadius: '16px',
            border: '1px solid #E5E7EB',
            background: '#FFFFFF',
            boxShadow: '0 8px 32px rgba(0,0,0,0.12)',
            overflow: 'hidden',
          }}
        >
          {/* Header */}
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              padding: '14px 16px',
              borderBottom: '1px solid #F3F4F6',
              background: '#FAFAFA',
            }}
          >
            <div>
              <div style={{ fontSize: '14px', fontWeight: 700, color: '#111827' }}>
                Theme Picker
              </div>
              <div style={{ fontSize: '11px', color: '#6B7280', marginTop: '2px' }}>
                Preview palettes live on this page
              </div>
            </div>
            <button
              onClick={() => setIsOpen(false)}
              style={{
                width: '28px',
                height: '28px',
                borderRadius: '8px',
                border: 'none',
                background: 'transparent',
                cursor: 'pointer',
                color: '#9CA3AF',
                fontSize: '18px',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
              aria-label="Close theme picker"
            >
              ×
            </button>
          </div>

          {/* Palette list */}
          <div style={{ maxHeight: '420px', overflowY: 'auto' }}>
            {PALETTES.map((palette) => (
              <button
                key={palette.id}
                onClick={() => handleSelect(palette)}
                style={{
                  width: '100%',
                  padding: '12px 16px',
                  border: 'none',
                  borderBottom: '1px solid #F3F4F6',
                  background: activeId === palette.id ? '#F9FAFB' : '#FFFFFF',
                  cursor: 'pointer',
                  textAlign: 'left',
                  display: 'flex',
                  alignItems: 'center',
                  gap: '12px',
                  transition: 'background 0.15s',
                }}
                onMouseEnter={(e) => {
                  if (activeId !== palette.id) e.currentTarget.style.background = '#FAFAFA';
                }}
                onMouseLeave={(e) => {
                  if (activeId !== palette.id) e.currentTarget.style.background = '#FFFFFF';
                }}
              >
                {/* Swatches */}
                <div style={{ display: 'flex', gap: '4px', flexShrink: 0 }}>
                  {palette.swatches.map((color, i) => (
                    <div
                      key={i}
                      style={{
                        width: '24px',
                        height: '24px',
                        borderRadius: '6px',
                        background: color,
                        border: '1px solid rgba(0,0,0,0.06)',
                      }}
                    />
                  ))}
                </div>

                {/* Name + description */}
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{
                    fontSize: '13px',
                    fontWeight: 600,
                    color: '#111827',
                    display: 'flex',
                    alignItems: 'center',
                    gap: '6px',
                  }}>
                    {palette.name}
                    {activeId === palette.id && (
                      <span style={{
                        fontSize: '10px',
                        fontWeight: 600,
                        color: '#FFFFFF',
                        background: '#111827',
                        padding: '2px 6px',
                        borderRadius: '4px',
                      }}>
                        ACTIVE
                      </span>
                    )}
                  </div>
                  <div style={{
                    fontSize: '11px',
                    color: '#6B7280',
                    marginTop: '2px',
                    lineHeight: '1.4',
                  }}>
                    {palette.description}
                  </div>
                </div>
              </button>
            ))}
          </div>

          {/* Footer */}
          <div
            style={{
              padding: '10px 16px',
              borderTop: '1px solid #F3F4F6',
              background: '#FAFAFA',
              display: 'flex',
              justifyContent: 'space-between',
              alignItems: 'center',
            }}
          >
            <button
              onClick={handleReset}
              style={{
                fontSize: '12px',
                fontWeight: 500,
                color: '#6B7280',
                background: 'transparent',
                border: 'none',
                cursor: 'pointer',
                padding: '4px 8px',
                borderRadius: '6px',
              }}
            >
              Reset to default
            </button>
            <div style={{ fontSize: '11px', color: '#9CA3AF' }}>
              Pick one → I'll apply it permanently
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

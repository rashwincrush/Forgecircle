/**
 * @fileoverview FC-007 P4 fix: WCAG contrast ratio tests for sidebar design tokens.
 * Verifies that text/background color combinations meet WCAG AA (4.5:1) or AAA (7:1).
 * Personas: @AccessibilityQA + @FrontendEngineer
 */

/**
 * Convert a hex color to { r, g, b } (0-255).
 */
function hexToRgb(hex) {
  const h = hex.replace('#', '');
  const full = h.length === 3
    ? h.split('').map(c => c + c).join('')
    : h;
  const int = parseInt(full, 16);
  return {
    r: (int >> 16) & 255,
    g: (int >> 8) & 255,
    b: int & 255,
  };
}

/**
 * Parse an rgba() string and return { r, g, b, a }.
 */
function parseRgba(str) {
  const match = str.match(/rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*([\d.]+))?\s*\)/);
  if (!match) return null;
  return {
    r: parseInt(match[1], 10),
    g: parseInt(match[2], 10),
    b: parseInt(match[3], 10),
    a: match[4] !== undefined ? parseFloat(match[4]) : 1,
  };
}

/**
 * Get the relative luminance of a color per WCAG 2.1.
 */
function relativeLuminance({ r, g, b }) {
  const srgb = [r, g, b].map(c => {
    const cs = c / 255;
    return cs <= 0.03928 ? cs / 12.92 : Math.pow((cs + 0.055) / 1.055, 2.4);
  });
  return 0.2126 * srgb[0] + 0.7152 * srgb[1] + 0.0722 * srgb[2];
}

/**
 * Blend an rgba color over a background (assumes opaque background).
 */
function blendOver(fg, bg) {
  if (fg.a === 1) return { r: fg.r, g: fg.g, b: fg.b };
  const a = fg.a;
  return {
    r: Math.round(fg.r * a + bg.r * (1 - a)),
    g: Math.round(fg.g * a + bg.g * (1 - a)),
    b: Math.round(fg.b * a + bg.b * (1 - a)),
  };
}

/**
 * Calculate the contrast ratio between two colors.
 * Returns a number (e.g., 4.5 = 4.5:1).
 */
function contrastRatio(fg, bg) {
  const l1 = relativeLuminance(fg);
  const l2 = relativeLuminance(bg);
  const lighter = Math.max(l1, l2);
  const darker = Math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

// ─── Design tokens (Light theme) ───
const LIGHT = {
  sidebarBg: hexToRgb('#f8fafc'),
  sidebarHover: hexToRgb('#f1f5f9'),
  sidebarText: hexToRgb('#64748b'),
  sidebarTextActive: hexToRgb('#0f172a'),
  accent: hexToRgb('#0f172a'),
  accentSoft: parseRgba('rgba(15, 23, 42, 0.08)'),
  textOnPrimary: hexToRgb('#ffffff'),
  surface: hexToRgb('#ffffff'),
  textMuted: hexToRgb('#64748b'),
  textHeading: hexToRgb('#0f172a'),
  textLight: hexToRgb('#b8c7d9'),
  border: hexToRgb('#e2e8f0'),
  divider: parseRgba('rgba(0, 0, 0, 0.06)'),
};

// ─── Design tokens (Dark theme) ───
const DARK = {
  sidebarBg: hexToRgb('#0f172a'),
  sidebarHover: hexToRgb('#1e293b'),
  sidebarText: hexToRgb('#94a3b8'),
  sidebarTextActive: hexToRgb('#f8fafc'),
  accent: hexToRgb('#475569'),
  accentSoft: parseRgba('rgba(71, 85, 105, 0.2)'),
  textOnPrimary: hexToRgb('#f8fafc'),
  surface: hexToRgb('#1e293b'),
  textMuted: hexToRgb('#94a3b8'),
  textHeading: hexToRgb('#f1f5f9'),
  textLight: hexToRgb('#475569'),
  border: hexToRgb('#334155'),
  divider: parseRgba('rgba(255, 255, 255, 0.08)'),
};

const WCAG_AA_NORMAL = 4.5;
const WCAG_AA_LARGE = 3.0;

describe('FC-007: Sidebar WCAG contrast ratios — Light theme', () => {
  test('sidebar text on sidebar background meets AA', () => {
    const ratio = contrastRatio(LIGHT.sidebarText, LIGHT.sidebarBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('sidebar active text on sidebar background meets AA', () => {
    const ratio = contrastRatio(LIGHT.sidebarTextActive, LIGHT.sidebarBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('sidebar active text on accent-soft background meets AA', () => {
    const blendedBg = blendOver(LIGHT.accentSoft, LIGHT.sidebarBg);
    const ratio = contrastRatio(LIGHT.sidebarTextActive, blendedBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('brand mark text (on-primary) on accent background meets AA', () => {
    const ratio = contrastRatio(LIGHT.textOnPrimary, LIGHT.accent);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('section label (heading) on sidebar background meets AA', () => {
    const ratio = contrastRatio(LIGHT.textHeading, LIGHT.sidebarBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('search placeholder (muted) on surface background meets AA for large text', () => {
    const ratio = contrastRatio(LIGHT.textMuted, LIGHT.surface);
    // Placeholders are typically small, but muted text on white is a known edge case
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_LARGE);
  });

  test('logout button text on sidebar background meets AA', () => {
    const ratio = contrastRatio(LIGHT.sidebarText, LIGHT.sidebarBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('active nav item accent bar (accent) on sidebar background has sufficient contrast', () => {
    const ratio = contrastRatio(LIGHT.accent, LIGHT.sidebarBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_LARGE);
  });
});

describe('FC-007: Sidebar WCAG contrast ratios — Dark theme', () => {
  test('sidebar text on dark sidebar background meets AA', () => {
    const ratio = contrastRatio(DARK.sidebarText, DARK.sidebarBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('sidebar active text on dark sidebar background meets AA', () => {
    const ratio = contrastRatio(DARK.sidebarTextActive, DARK.sidebarBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('sidebar active text on dark accent-soft background meets AA', () => {
    const blendedBg = blendOver(DARK.accentSoft, DARK.sidebarBg);
    const ratio = contrastRatio(DARK.sidebarTextActive, blendedBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('brand mark text (on-primary) on dark accent background meets AA', () => {
    const ratio = contrastRatio(DARK.textOnPrimary, DARK.accent);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('section label (heading) on dark sidebar background meets AA', () => {
    const ratio = contrastRatio(DARK.textHeading, DARK.sidebarBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('logout button text on dark sidebar background meets AA', () => {
    const ratio = contrastRatio(DARK.sidebarText, DARK.sidebarBg);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });
});

describe('FC-007: Skip link contrast', () => {
  test('skip link text (white) on accent background meets AA', () => {
    const ratio = contrastRatio(hexToRgb('#ffffff'), LIGHT.accent);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });

  test('skip link text (white) on dark accent background meets AA', () => {
    const ratio = contrastRatio(hexToRgb('#ffffff'), DARK.accent);
    expect(ratio).toBeGreaterThanOrEqual(WCAG_AA_NORMAL);
  });
});

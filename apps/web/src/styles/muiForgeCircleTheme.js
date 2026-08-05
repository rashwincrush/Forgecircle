/**
 * ForgeCircle MUI Theme Bridge
 *
 * Centralized MUI v5 theme that aligns MUI components with the ForgeCircle
 * brand language defined in `brand-tokens.css`.
 *
 * Rules:
 * - This is the only place where concrete JS colour literals for MUI are allowed.
 * - All colour/radius/shadow values intentionally mirror `--fc-*` CSS tokens and
 *   must remain synchronized with `brand-tokens.css`.
 * - Do not add new MUI screens or components; this bridge exists only to stop
 *   the spread of default MUI blue while heavy modules are migrated one by one.
 */

import { createTheme } from '@mui/material/styles';

// These numbers mirror the CSS layer contract in `brand-tokens.css`.
// They are duplicated here because MUI theme.zIndex requires JS numbers.
const LAYERS = {
  base: 0,
  stickyHeader: 30,
  sidebar: 40,
  skipLink: 100,
  popover: 110,
  sidebarFlyout: 120,
  roleplayBanner: 130,
  drawer: 140,
  modalOverlay: 150,
  modalContent: 160,
  toast: 170,
};

// Brand palette mirrors the locked monochrome --fc-* tokens in brand-tokens.css.
const BRAND = {
  primary: '#0F172A',
  primaryHover: '#1E293B',
  primarySoft: 'rgba(15, 23, 42, 0.08)',
  primaryText: '#0F172A',
  secondary: '#334155',
  secondarySoft: '#F1F5F9',
  secondaryText: '#334155',
  background: '#f1f5f9',
  surface: '#FFFFFF',
  textHeading: '#0F172A',
  textBody: '#475569',
  textMuted: '#64748B',
  border: '#E2E8F0',
  borderStrong: '#CBD5E1',
  divider: 'rgba(0, 0, 0, 0.06)',
  success: '#475569',
  successSoft: '#f1f5f9',
  successText: '#1e293b',
  error: '#475569',
  errorSoft: '#f1f5f9',
  errorText: '#1e293b',
  info: '#0F172A',
  infoSoft: '#F1F5F9',
};

const forgeCircleTheme = createTheme({
  palette: {
    mode: 'light',
    primary: {
      main: BRAND.primary,
      light: BRAND.primarySoft,
      dark: BRAND.primaryHover,
      contrastText: '#FFFFFF',
    },
    secondary: {
      main: BRAND.secondary,
      light: BRAND.secondarySoft,
      dark: BRAND.primaryHover,
      contrastText: '#FFFFFF',
    },
    info: {
      main: BRAND.info,
      light: BRAND.infoSoft,
      dark: BRAND.primaryHover,
      contrastText: '#FFFFFF',
    },
    success: {
      main: BRAND.success,
      light: BRAND.successSoft,
      dark: BRAND.successText,
      contrastText: '#FFFFFF',
    },
    warning: {
      main: BRAND.secondary,
      light: BRAND.secondarySoft,
      dark: BRAND.primaryHover,
      contrastText: '#FFFFFF',
    },
    error: {
      main: BRAND.error,
      light: BRAND.errorSoft,
      dark: BRAND.errorText,
      contrastText: '#FFFFFF',
    },
    background: {
      default: BRAND.background,
      paper: BRAND.surface,
    },
    text: {
      primary: BRAND.textHeading,
      secondary: BRAND.textBody,
      disabled: BRAND.textMuted,
    },
    divider: BRAND.divider,
  },
  typography: {
    fontFamily: "'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif",
    h1: { fontWeight: 700, color: BRAND.textHeading },
    h2: { fontWeight: 700, color: BRAND.textHeading },
    h3: { fontWeight: 600, color: BRAND.textHeading },
    h4: { fontWeight: 600, color: BRAND.textHeading },
    h5: { fontWeight: 600, color: BRAND.textHeading },
    h6: { fontWeight: 600, color: BRAND.textHeading },
    subtitle1: { fontWeight: 500, color: BRAND.textBody },
    subtitle2: { fontWeight: 500, color: BRAND.textBody },
    body1: { color: BRAND.textBody },
    body2: { color: BRAND.textBody },
    button: { fontWeight: 600, textTransform: 'none' },
    caption: { color: BRAND.textMuted },
  },
  shape: {
    borderRadius: 12,
  },
  zIndex: {
    appBar: LAYERS.stickyHeader,
    drawer: LAYERS.drawer,
    modal: LAYERS.modalOverlay,
    snackbar: LAYERS.toast,
    tooltip: LAYERS.popover,
    speedDial: LAYERS.roleplayBanner,
  },
  components: {
    MuiButton: {
      styleOverrides: {
        root: {
          borderRadius: 10,
          textTransform: 'none',
          fontWeight: 600,
          boxShadow: 'none',
          '&:hover': { boxShadow: '0 2px 8px rgba(15, 23, 42, 0.12)' },
          '&:active': { transform: 'scale(0.98)' },
        },
        containedPrimary: {
          backgroundColor: BRAND.primary,
          color: '#FFFFFF',
          '&:hover': { backgroundColor: BRAND.primaryHover },
          '&:disabled': { opacity: 0.5 },
        },
        containedSecondary: {
          backgroundColor: BRAND.secondary,
          color: '#FFFFFF',
          '&:hover': { backgroundColor: BRAND.primaryHover },
        },
        outlined: {
          borderColor: BRAND.border,
          color: BRAND.textHeading,
          '&:hover': { backgroundColor: BRAND.secondarySoft, borderColor: BRAND.borderStrong },
        },
      },
    },
    MuiCard: {
      styleOverrides: {
        root: {
          borderRadius: 16,
          backgroundColor: BRAND.surface,
          border: `1px solid ${BRAND.border}`,
          boxShadow: '0 1px 2px 0 rgba(15, 23, 42, 0.04)',
        },
      },
    },
    MuiPaper: {
      styleOverrides: {
        root: {
          backgroundImage: 'none',
        },
        rounded: {
          borderRadius: 16,
        },
      },
    },
    MuiInputBase: {
      styleOverrides: {
        root: {
          borderRadius: 12,
        },
      },
    },
    MuiOutlinedInput: {
      styleOverrides: {
        root: {
          borderRadius: 12,
          '& fieldset': { borderColor: BRAND.border },
          '&:hover fieldset': { borderColor: BRAND.borderStrong },
          '&.Mui-focused fieldset': { borderColor: BRAND.primary },
        },
      },
    },
    MuiDialog: {
      styleOverrides: {
        root: {
          zIndex: `${LAYERS.modalOverlay} !important`,
        },
        paper: {
          borderRadius: 16,
          boxShadow: '0 4px 12px rgba(15, 23, 42, 0.06)',
        },
      },
    },
    MuiDrawer: {
      styleOverrides: {
        root: {
          zIndex: `${LAYERS.drawer} !important`,
        },
        paper: {
          borderRadius: 0,
        },
      },
    },
    MuiTooltip: {
      styleOverrides: {
        popper: {
          zIndex: LAYERS.popover,
        },
        tooltip: {
          backgroundColor: BRAND.textHeading,
          color: '#FFFFFF',
          borderRadius: 8,
          fontSize: 12,
        },
      },
    },
    MuiChip: {
      styleOverrides: {
        root: {
          borderRadius: 9999,
          fontWeight: 500,
          fontSize: 12,
        },
        colorPrimary: {
          backgroundColor: BRAND.primarySoft,
          color: BRAND.primaryText,
        },
        colorSecondary: {
          backgroundColor: BRAND.secondarySoft,
          color: BRAND.secondaryText,
        },
        colorSuccess: {
          backgroundColor: BRAND.successSoft,
          color: BRAND.successText,
        },
        colorError: {
          backgroundColor: BRAND.errorSoft,
          color: BRAND.errorText,
        },
      },
    },
    MuiTableCell: {
      styleOverrides: {
        root: {
          borderBottom: `1px solid ${BRAND.divider}`,
          color: BRAND.textBody,
        },
        head: {
          color: BRAND.textHeading,
          fontWeight: 600,
          backgroundColor: BRAND.secondarySoft,
        },
      },
    },
    MuiTableRow: {
      styleOverrides: {
        root: {
          '&:hover': { backgroundColor: BRAND.secondarySoft },
        },
      },
    },
    MuiPaginationItem: {
      styleOverrides: {
        root: {
          borderRadius: 10,
          '&.Mui-selected': {
            backgroundColor: BRAND.primary,
            color: '#FFFFFF',
            '&:hover': { backgroundColor: BRAND.primaryHover },
          },
        },
      },
    },
    MuiCssBaseline: {
      styleOverrides: {
        ':focus-visible': {
          outline: `2px solid ${BRAND.primary}`,
          outlineOffset: 2,
        },
      },
    },
  },
});

export default forgeCircleTheme;

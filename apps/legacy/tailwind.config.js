/** @type {import('tailwindcss').Config} */
const safeRequire = (name) => {
  try { return require(name); } catch (_) { return null; }
};

const forms = safeRequire('@tailwindcss/forms');
const typography = safeRequire('@tailwindcss/typography');

module.exports = {
  darkMode: 'class',
  content: [
    "./public/index.html",
    "./src/**/*.{js,jsx,ts,tsx}",
  ],
  theme: {
    extend: {
      fontFamily: {
        'serif': ['"Playfair Display"', 'serif'],
        'sans': ['Inter', '-apple-system', 'BlinkMacSystemFont', '"Segoe UI"', 'Roboto', 'sans-serif'],
      },
      colors: {
        // ─── shadcn semantic tokens (wired to CSS variables) ───
        border: 'var(--border)',
        input: 'var(--input)',
        ring: 'var(--ring)',
        background: 'var(--background)',
        foreground: 'var(--foreground)',
        primary: {
          DEFAULT: 'var(--primary)',
          foreground: 'var(--primary-foreground)',
        },
        secondary: {
          DEFAULT: 'var(--secondary)',
          foreground: 'var(--secondary-foreground)',
        },
        destructive: {
          DEFAULT: 'var(--destructive)',
          foreground: 'var(--destructive-foreground)',
        },
        muted: {
          DEFAULT: 'var(--muted)',
          foreground: 'var(--muted-foreground)',
        },
        accent: {
          DEFAULT: 'var(--accent)',
          foreground: 'var(--accent-foreground)',
        },
        popover: {
          DEFAULT: 'var(--popover)',
          foreground: 'var(--popover-foreground)',
        },
        card: {
          DEFAULT: 'var(--card)',
          foreground: 'var(--card-foreground)',
        },
        success: {
          DEFAULT: 'var(--success)',
          foreground: 'var(--success-foreground)',
        },
        warning: {
          DEFAULT: 'var(--warning)',
          foreground: 'var(--warning-foreground)',
        },
        info: {
          DEFAULT: 'var(--info)',
          foreground: 'var(--info-foreground)',
        },
        chart: {
          1: 'var(--chart-1)',
          2: 'var(--chart-2)',
          3: 'var(--chart-3)',
          4: 'var(--chart-4)',
          5: 'var(--chart-5)',
        },
        // ─── Brand ocean scale (remapped to Teal & Amber palette) ───
        ocean: {
          50: '#F3F6FB',    /* fc-bg */
          100: '#CCFBF1',   /* fc-primary-soft */
          200: '#E2E8F0',   /* fc-border */
          300: '#99F6E4',   /* teal-200 */
          400: '#14B8A6',   /* teal-400 */
          500: '#0D9488',   /* fc-primary */
          600: '#0F766E',   /* fc-primary-hover */
          700: '#115E59',   /* fc-primary-text */
          800: '#134E4A',   /* dark teal */
          900: '#111B2E',   /* fc-sidebar */
          950: '#0F172A',   /* near-black */
        },
        // Semantic color tokens for consistency
        semantic: {
          // Text colors - all meet WCAG AA contrast on white
          'text-primary': '#111827',      // gray-900, contrast 16:1
          'text-secondary': '#4b5563',    // gray-600, contrast 7:1
          'text-muted': '#6b7280',         // gray-500, contrast 5.3:1
          'text-disabled': '#9ca3af',      // gray-400, contrast 3:1 (large text only)
          // Surface colors
          'surface-primary': '#ffffff',
          'surface-secondary': '#f9fafb',  // gray-50
          'surface-tertiary': '#f3f4f6',   // gray-100
          // Border colors
          'border-default': '#e5e7eb',     // gray-200
          'border-strong': '#d1d5db',      // gray-300
          // Status colors - all meet WCAG AA on white
          'success': '#059669',            // emerald-600, contrast 4.5:1
          'success-bg': '#d1fae5',         // emerald-100
          'warning': '#d97706',            // amber-600, contrast 4.5:1
          'warning-bg': '#fef3c7',         // amber-100
          'error': '#dc2626',              // red-600, contrast 4.5:1
          'error-bg': '#fee2e2',           // red-100
          'info': '#0D9488',               // teal primary, contrast 4.5:1
          'info-bg': '#CCFBF1',            // teal-soft
        },
      },
      // Standardized spacing scale (4px base)
      spacing: {
        '0.5': '2px',
        '1': '4px',
        '1.5': '6px',
        '2': '8px',
        '2.5': '10px',
        '3': '12px',
        '4': '16px',
        '5': '20px',
        '6': '24px',
        '7': '28px',
        '8': '32px',
        '9': '36px',
        '10': '40px',
        '11': '44px',
        '12': '48px',
        '14': '56px',
        '16': '64px',
        '20': '80px',
        '24': '96px',
        '28': '112px',
        '32': '128px',
      },
      // Typography scale with proper line heights
      fontSize: {
        'fluid-h1': ['clamp(1.5rem, 2vw + 1rem, 2.25rem)', { lineHeight: '1.2' }],
        'fluid-h2': ['clamp(1.25rem, 1.5vw + 1rem, 1.75rem)', { lineHeight: '1.25' }],
        // Atomic typography scale
        'xs': ['0.75rem', { lineHeight: '1rem' }],        // 12px / 16px
        'sm': ['0.875rem', { lineHeight: '1.25rem' }],    // 14px / 20px
        'base': ['1rem', { lineHeight: '1.5rem' }],       // 16px / 24px
        'lg': ['1.125rem', { lineHeight: '1.75rem' }],    // 18px / 28px
        'xl': ['1.25rem', { lineHeight: '1.75rem' }],     // 20px / 28px
        '2xl': ['1.5rem', { lineHeight: '2rem' }],        // 24px / 32px
        '3xl': ['1.875rem', { lineHeight: '2.25rem' }],   // 30px / 36px
        '4xl': ['2.25rem', { lineHeight: '2.5rem' }],     // 36px / 40px
      },
      // Animation timing for interactions
      transitionDuration: {
        'micro': '100ms',   // Button press, checkbox toggle
        'fast': '150ms',    // Hover states
        'normal': '200ms',  // Focus, small transitions
        'slow': '300ms',    // Modal open/close, drawer
        'slower': '500ms',  // Page transitions
      },
      transitionTimingFunction: {
        'ease-out-expo': 'cubic-bezier(0.16, 1, 0.3, 1)',
        'ease-in-out-expo': 'cubic-bezier(0.87, 0, 0.13, 1)',
      },
      // Border radius scale
      borderRadius: {
        'none': '0',
        'sm': 'var(--radius-sm, 4px)',
        'DEFAULT': 'var(--radius, 6px)',
        'md': 'var(--radius-md, 8px)',
        'lg': 'var(--radius-lg, 12px)',
        'xl': 'var(--radius-xl, 16px)',
        '2xl': '20px',
        '3xl': '24px',
        'full': '9999px',
      },
      // Box shadows for elevation
      boxShadow: {
        'xs': '0 1px 2px 0 rgb(0 0 0 / 0.05)',
        'sm': '0 1px 3px 0 rgb(0 0 0 / 0.1), 0 1px 2px -1px rgb(0 0 0 / 0.1)',
        'DEFAULT': '0 4px 6px -1px rgb(0 0 0 / 0.1), 0 2px 4px -2px rgb(0 0 0 / 0.1)',
        'md': '0 4px 6px -1px rgb(0 0 0 / 0.1), 0 2px 4px -2px rgb(0 0 0 / 0.1)',
        'lg': '0 10px 15px -3px rgb(0 0 0 / 0.1), 0 4px 6px -4px rgb(0 0 0 / 0.1)',
        'focus': '0 0 0 3px rgba(13, 148, 136, 0.4)',  // teal primary with opacity
        'focus-error': '0 0 0 3px rgba(220, 38, 38, 0.4)',  // red-600 with opacity
      },
      // Z-index scale
      zIndex: {
        'dropdown': '1000',
        'sticky': '1020',
        'fixed': '1030',
        'modal-backdrop': '1040',
        'modal': '1050',
        'popover': '1060',
        'tooltip': '1070',
        'toast': '1080',
      },
    },
    // Breakpoints for responsive design
    screens: {
      'xs': '375px',
      'sm': '640px',
      'md': '768px',
      'lg': '1024px',
      'xl': '1280px',
      '2xl': '1536px',
    },
    keyframes: {
      // Preserve defaults
      'spin': { to: { transform: 'rotate(360deg)' } },
      'ping': { '75%, 100%': { transform: 'scale(2)', opacity: '0' } },
      'pulse': { '50%': { opacity: '0.5' } },
      'bounce': { '0%, 100%': { transform: 'translateY(-25%)', animationTimingFunction: 'cubic-bezier(0.8,0,1,1)' }, '50%': { transform: 'none', animationTimingFunction: 'cubic-bezier(0,0,0.2,1)' } },
      // Custom
      'accordion-down': {
        from: { height: '0' },
        to: { height: 'var(--radix-accordion-content-height)' },
      },
      'accordion-up': {
        from: { height: 'var(--radix-accordion-content-height)' },
        to: { height: '0' },
      },
      // shadcn animate-in/out equivalents (defined manually since
      // tailwindcss-animate plugin is incompatible with CRA's PostCSS)
      'fade-in': { from: { opacity: '0' }, to: { opacity: '1' } },
      'fade-out': { from: { opacity: '1' }, to: { opacity: '0' } },
      'zoom-in': { from: { transform: 'scale(0.95)' }, to: { transform: 'scale(1)' } },
      'zoom-out': { from: { transform: 'scale(1)' }, to: { transform: 'scale(0.95)' } },
      'slide-in-from-top': { from: { transform: 'translateY(-8px)' }, to: { transform: 'translateY(0)' } },
      'slide-in-from-bottom': { from: { transform: 'translateY(8px)' }, to: { transform: 'translateY(0)' } },
      'slide-in-from-left': { from: { transform: 'translateX(-8px)' }, to: { transform: 'translateX(0)' } },
      'slide-in-from-right': { from: { transform: 'translateX(8px)' }, to: { transform: 'translateX(0)' } },
    },
    animation: {
      // Preserve defaults
      'spin': 'spin 1s linear infinite',
      'ping': 'ping 1s cubic-bezier(0, 0, 0.2, 1) infinite',
      'pulse': 'pulse 2s cubic-bezier(0.4, 0, 0.6, 1) infinite',
      'bounce': 'bounce 1s infinite',
      // Custom
      'accordion-down': 'accordion-down 0.2s ease-out',
      'accordion-up': 'accordion-up 0.2s ease-out',
      'fade-in': 'fade-in 0.2s ease-out',
      'fade-out': 'fade-out 0.15s ease-in',
      'zoom-in': 'zoom-in 0.2s ease-out',
      'zoom-out': 'zoom-out 0.15s ease-in',
      'slide-in-from-top': 'slide-in-from-top 0.2s ease-out',
      'slide-in-from-bottom': 'slide-in-from-bottom 0.2s ease-out',
      'slide-in-from-left': 'slide-in-from-left 0.2s ease-out',
      'slide-in-from-right': 'slide-in-from-right 0.2s ease-out',
    },
  },
  plugins: [
    forms,
    typography,
  ].filter(Boolean),
};
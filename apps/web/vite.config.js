import { defineConfig, loadEnv } from 'vite';
import react from '@vitejs/plugin-react';
import svgr from 'vite-plugin-svgr';
import path from 'path';

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '');

  // Map VITE_* env vars back to REACT_APP_* for backward compatibility
  // This allows existing process.env.REACT_APP_* references to work in Vite
  // without changing every source file. New code should use import.meta.env.VITE_*
  const processEnv = {
    NODE_ENV: mode,
    // Map VITE_ prefixed vars to REACT_APP_ prefixed vars
    REACT_APP_SUPABASE_URL: env.VITE_SUPABASE_URL || env.REACT_APP_SUPABASE_URL || '',
    REACT_APP_SUPABASE_ANON_KEY: env.VITE_SUPABASE_ANON_KEY || env.REACT_APP_SUPABASE_ANON_KEY || '',
    REACT_APP_SUPABASE_KEY: env.VITE_SUPABASE_KEY || env.REACT_APP_SUPABASE_KEY || '',
    REACT_APP_SENTRY_DSN: env.VITE_SENTRY_DSN || env.REACT_APP_SENTRY_DSN || '',
    REACT_APP_SENTRY_ENVIRONMENT: env.VITE_SENTRY_ENVIRONMENT || env.REACT_APP_SENTRY_ENVIRONMENT || '',
    REACT_APP_SENTRY_TRACES_SAMPLE_RATE: env.VITE_SENTRY_TRACES_SAMPLE_RATE || env.REACT_APP_SENTRY_TRACES_SAMPLE_RATE || '',
    REACT_APP_SENTRY_ENABLED_IN_DEV: env.VITE_SENTRY_ENABLED_IN_DEV || env.REACT_APP_SENTRY_ENABLED_IN_DEV || '',
    REACT_APP_RELEASE_VERSION: env.VITE_RELEASE_VERSION || env.REACT_APP_RELEASE_VERSION || '',
    REACT_APP_APP_VERSION: env.VITE_APP_VERSION || env.REACT_APP_APP_VERSION || '',
    REACT_APP_SLO_ALERT_WEBHOOK_URL: env.VITE_SLO_ALERT_WEBHOOK_URL || env.REACT_APP_SLO_ALERT_WEBHOOK_URL || '',
    REACT_APP_SLO_ALERT_SOURCE: env.VITE_SLO_ALERT_SOURCE || env.REACT_APP_SLO_ALERT_SOURCE || '',
    // FC-SEC-P4: GROQ API key removed from client bundle — never expose API keys in frontend code.
    // Groq calls must go through a server-side edge function proxy.
  };

  return {
    plugins: [
      {
        name: 'treat-js-as-jsx',
        enforce: 'pre',
        resolveId(source, importer) {
          if (source.endsWith('.js') && importer && importer.includes('/src/')) {
            // Resolve .js imports to .jsx if the .jsx file exists
            return null; // Let Vite's default resolver handle it
          }
          return null;
        },
        async transform(code, id) {
          if (id.endsWith('.js') && id.includes('/src/')) {
            // Use esbuild to transform JSX in .js files
            const { transform } = await import('esbuild');
            const result = await transform(code, {
              loader: 'jsx',
              jsx: 'automatic',
              target: 'esnext',
              sourcemap: true,
            });
            return { code: result.code, map: result.map || null };
          }
          return null;
        },
      },
      react(),
      svgr(),
    ],
    resolve: {
      alias: {
        '@': path.resolve(__dirname, './src'),
      },
    },
    optimizeDeps: {
      esbuildOptions: {
        loader: {
          '.js': 'jsx',
        },
      },
    },
    server: {
      port: 3000,
      open: true,
      headers: {
        'Content-Security-Policy': [
          "default-src 'self'",
          "script-src 'self' 'unsafe-inline' 'unsafe-eval' https://cdn.jsdelivr.net https://va.vercel-scripts.com",
          "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com",
          "font-src 'self' https://fonts.gstatic.com data:",
          "img-src 'self' data: blob: https: https://*.supabase.co https://avatars.githubusercontent.com https://lh3.googleusercontent.com https://res.cloudinary.com",
          "connect-src 'self' https://*.supabase.co wss://*.supabase.co http://127.0.0.1:54321 ws://127.0.0.1:54321 http://localhost:54321 ws://localhost:54321 https://api.groq.com https://api.openrouter.ai https://api.cerebras.ai https://api.resend.com https://va.vercel-scripts.com https://fonts.googleapis.com",
          "frame-ancestors 'none'",
          "base-uri 'self'",
          "form-action 'self'",
          "object-src 'none'",
        ].join('; '),
        'X-Content-Type-Options': 'nosniff',
        'X-Frame-Options': 'DENY',
        'Referrer-Policy': 'strict-origin-when-cross-origin',
        'Permissions-Policy': 'camera=(), microphone=(), geolocation=(self)',
        'Strict-Transport-Security': 'max-age=31536000; includeSubDomains; preload',
      },
    },
    build: {
      outDir: 'build',
      sourcemap: process.env.NODE_ENV === 'development',
      chunkSizeWarningLimit: 1500,
      rollupOptions: {
        output: {
          manualChunks: {
            'vendor-react': ['react', 'react-dom', 'react-router-dom'],
            'vendor-supabase': ['@supabase/supabase-js'],
            'vendor-toast': ['react-hot-toast'],
            'vendor-icons': ['lucide-react', '@heroicons/react'],
            'vendor-utils': ['date-fns', 'dompurify'],
            'vendor-query': ['@tanstack/react-query'],
            'vendor-mui': ['@mui/material', '@mui/icons-material'],
            'vendor-charts': ['recharts'],
            'vendor-calendar': ['react-big-calendar'],
            'vendor-pdf': ['html2canvas', 'jspdf'],
          },
        },
      },
    },
    define: {
      'process.env': JSON.stringify(processEnv),
    },
  };
});

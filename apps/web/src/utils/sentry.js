/**
 * Sentry Error Tracking Integration
 *
 * Centralized error tracking and performance monitoring for production.
 * Integrates with the existing logger utility for seamless error capture.
 *
 * Setup required:
 * 1. Install: npm install @sentry/react
 * 2. Set REACT_APP_SENTRY_DSN in Vercel dashboard or .env
 * 3. Call initSentry() in index.js before rendering
 */

import * as Sentry from "@sentry/react";

const MODE = process.env.NODE_ENV || 'development';
const isProd = MODE === 'production';

/**
 * Sanitize values written to console logs to prevent log forging and
 * control-character injection. Removes/replaces CR/LF and other control chars.
 */
const sanitizeLogString = (value) => {
  if (value == null) return '';
  return String(value)
    .split('')
    .map((char) => {
      const code = char.charCodeAt(0);
      // Allow printable ASCII; replace control characters with replacement char.
      return code >= 32 && code <= 126 ? char : '\uFFFD';
    })
    .join('');
};

const sanitizeLogContext = (value) => {
  if (value === null || value === undefined) return value;
  if (typeof value === 'string') return sanitizeLogString(value);
  if (typeof value === 'object') {
    try {
      return JSON.parse(JSON.stringify(value, (k, v) => {
        if (typeof v === 'string') return sanitizeLogString(v);
        return v;
      }));
    } catch {
      return '[UNSERIALIZABLE_CONTEXT]';
    }
  }
  return value;
};

/**
 * Parse tracesSampleRate safely with bounds checking
 */
const getTracesSampleRate = () => {
  const raw = process.env.REACT_APP_SENTRY_TRACES_SAMPLE_RATE;
  if (!raw) return 0.05;
  const parsed = parseFloat(raw);
  if (Number.isNaN(parsed)) return 0.05;
  if (parsed < 0) return 0;
  if (parsed > 1) return 1;
  return parsed;
};

/**
 * Initialize Sentry with configuration
 * Call this once at app startup
 */
export const initSentry = () => {
  // Only initialize in production (or if explicitly enabled in dev)
  const enabledInDev = process.env.REACT_APP_SENTRY_ENABLED_IN_DEV === 'true';
  if (!isProd && !enabledInDev) {
    return;
  }

  const dsn = process.env.REACT_APP_SENTRY_DSN;

  if (!dsn) {
    if (!isProd) {
      // eslint-disable-next-line no-console
      console.warn('[Sentry] DSN not configured. Error tracking disabled.');
    }
    return;
  }

  Sentry.init({
    dsn,
    integrations: [
      Sentry.browserTracingIntegration(),
    ],

    // Performance monitoring
    tracesSampleRate: getTracesSampleRate(),

    // Environment and release tracking
    environment: process.env.REACT_APP_SENTRY_ENVIRONMENT || MODE,
    release: process.env.REACT_APP_RELEASE_VERSION || process.env.REACT_APP_APP_VERSION || 'unknown',

    // Before send hook to sanitize sensitive data
    beforeSend: (event) => {
      // Redact sensitive data from error reports
      if (event.request && event.request.headers) {
        delete event.request.headers['Authorization'];
        delete event.request.headers['Cookie'];
        delete event.request.headers['apikey'];
      }

      // Redact user email from context
      if (event.user && event.user.email) {
        event.user.email = '[REDACTED]';
      }

      // Redact query parameters that might contain tokens
      if (event.request && event.request.query_string) {
        const sensitiveParams = ['token', 'access_token', 'refresh_token', 'api_key', 'secret', 'password', 'otp'];
        const query = event.request.query_string;
        sensitiveParams.forEach(param => {
          if (query.includes(param)) {
            event.request.query_string = '[REDACTED]';
          }
        });
      }

      // P2-SEC: Redact PII from extra context and breadcrumbs
      const PII_KEYS = ['email', 'phone', 'phone_number', 'date_of_birth', 'dob', 'address', 'aadhaar', 'pan', 'password', 'token', 'secret'];
      if (event.extra) {
        for (const key of Object.keys(event.extra)) {
          if (PII_KEYS.some(pii => key.toLowerCase().includes(pii))) {
            event.extra[key] = '[REDACTED]';
          }
        }
      }
      if (event.contexts) {
        for (const ctxKey of Object.keys(event.contexts)) {
          const ctx = event.contexts[ctxKey];
          if (typeof ctx === 'object' && ctx !== null) {
            for (const key of Object.keys(ctx)) {
              if (PII_KEYS.some(pii => key.toLowerCase().includes(pii))) {
                ctx[key] = '[REDACTED]';
              }
            }
          }
        }
      }

      // Redact PII from breadcrumb messages
      if (event.breadcrumbs) {
        event.breadcrumbs.forEach(crumb => {
          if (crumb.message) {
            // Redact email patterns
            crumb.message = crumb.message.replace(/[\w.+-]+@[\w.-]+\.\w+/g, '[REDACTED]');
            // Redact phone patterns (Indian format)
            crumb.message = crumb.message.replace(/\b\d{10}\b/g, '[REDACTED]');
          }
        });
      }

      return event;
    },

    // Ignore common non-actionable errors
    ignoreErrors: [
      // Network errors
      'Network Error',
      'Failed to fetch',
      'NetworkError',
      // React specific
      'ResizeObserver loop',
      'Request aborted',
      // Browser extensions
      /.*extension.*/i,
      'chrome-extension',
      'moz-extension',
    ],

    // Deny URLs from extensions and known problematic sources
    denyUrls: [
      /extensions\//i,
      /^chrome:\/\//i,
      /^chrome-extension:\/\//i,
      /^moz-extension:\/\//i,
    ],
  });
};

/**
 * Capture an exception with Sentry
 * Use this for explicit error tracking
 *
 * @param {Error} error - The error to capture
 * @param {Object} context - Additional context
 * @param {string} context.component - Component name
 * @param {string} context.action - Action being performed
 * @param {Object} context.extra - Extra data to attach
 */
export const captureException = (error, context = {}) => {
  if (!isProd) {
    // Log to console in development with constant format string and sanitized values
    // eslint-disable-next-line no-console
    console.error('[Sentry] Would capture: %s %o', sanitizeLogString(error?.message || error), sanitizeLogContext(context));
    return;
  }

  Sentry.withScope((scope) => {
    // Set tags
    if (context.component) {
      scope.setTag('component', context.component);
    }
    if (context.action) {
      scope.setTag('action', context.action);
    }
    if (context.severity) {
      scope.setLevel(context.severity);
    }

    // Set extra context
    if (context.extra) {
      Object.entries(context.extra).forEach(([key, value]) => {
        // Sanitize values before sending
        scope.setContext(key, sanitizeContext(value));
      });
    }

    // Capture the exception
    Sentry.captureException(error);
  });
};

/**
 * Capture a message with Sentry
 * Use this for important events that aren't errors
 *
 * @param {string} message - Message to capture
 * @param {string} level - Level: 'info', 'warning', 'error'
 * @param {Object} context - Additional context
 */
export const captureMessage = (message, level = 'info', context = {}) => {
  if (!isProd) {
    // eslint-disable-next-line no-console
    console.log('[Sentry] %s: %s %o', sanitizeLogString(level), sanitizeLogString(message), sanitizeLogContext(context));
    return;
  }

  Sentry.withScope((scope) => {
    scope.setLevel(level);

    if (context.component) {
      scope.setTag('component', context.component);
    }
    if (context.action) {
      scope.setTag('action', context.action);
    }

    Sentry.captureMessage(message);
  });
};

/**
 * Set user context for Sentry
 * Call this when user logs in
 *
 * @param {Object} user - User object
 * @param {string} user.id - User ID
 * @param {string} user.role - User role
 */
export const setUser = (user) => {
  if (!user) {
    Sentry.setUser(null);
    return;
  }

  Sentry.setUser({
    id: user.id,
    role: user.role,
    // Never send email - privacy protection
    username: user.id, // Use ID as identifier
  });
};

/**
 * Start a performance transaction
 * NOTE: Deprecated in modern Sentry; use browserTracingIntegration instead
 * @param {string} name - Transaction name
 * @param {string} op - Operation type
 * @returns {Object} Transaction object
 */
export const startTransaction = (name, op = 'custom') => {
  // DEPRECATED: browserTracingIntegration handles this automatically
  // eslint-disable-next-line no-console
  console.warn('[Sentry] startTransaction is deprecated. Use browserTracingIntegration.');
  return null;
};

/**
 * Wrap a function with performance tracking
 * NOTE: Deprecated in modern Sentry
 * @param {Function} fn - Function to wrap
 * @param {string} name - Transaction name
 * @returns {Function} Wrapped function
 */
export const withPerformanceTracking = (fn, name) => {
  // DEPRECATED: Returns original function without tracking
  return fn;
};

/**
 * Sanitize context data for Sentry
 * Removes potentially sensitive information
 */
const sanitizeContext = (value) => {
  if (value === null || value === undefined) return value;

  if (typeof value === 'string') {
    // Redact sensitive patterns
    return value
      .replace(/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/gi, '[UUID]')
      .replace(/[\w.+-]+@[\w.-]+\.[A-Za-z]+/g, '[EMAIL]')
      .replace(/(password|token|secret|key|auth)['":\s]*['"]?[^'",\s}]{4,}/gi, '[SENSITIVE]');
  }

  if (typeof value === 'object') {
    if (Array.isArray(value)) {
      return value.map(sanitizeContext);
    }
    const sanitized = {};
    for (const [key, val] of Object.entries(value)) {
      // Skip sensitive keys entirely
      const sensitiveKeys = ['password', 'token', 'secret', 'key', 'authorization', 'cookie', 'session', 'credentials'];
      if (sensitiveKeys.some(k => key.toLowerCase().includes(k))) {
        sanitized[key] = '[REDACTED]';
      } else {
        sanitized[key] = sanitizeContext(val);
      }
    }
    return sanitized;
  }

  return value;
};

/**
 * Error boundary component for React
 * Wraps components to catch and report errors
 */
export const SentryErrorBoundary = Sentry.ErrorBoundary;

/**
 * Profiler component for React performance tracking
 */
export const SentryProfiler = Sentry.Profiler;

/**
 * withProfiler HOC for wrapping components
 */
export const withProfiler = Sentry.withProfiler;

export default Sentry;

import React from 'react';
import { AlertTriangle, RefreshCw, Home } from 'lucide-react';
import { Link } from 'react-router-dom';
import logger from '../../utils/logger';

/**
 * ErrorBoundary - Catches JavaScript errors in child components
 * Prevents full app crashes and shows a graceful fallback UI
 *
 * ERROR BOUNDARY STANDARDIZATION (audit-2026-07-17):
 * The codebase has 4 error boundary variants. This is the canonical general-purpose
 * boundary. The variants exist for good reasons but should converge over time:
 *
 * 1. ErrorBoundary (this file) — General-purpose, used at page/route level.
 *    Fallback: retry, reload, go to dashboard. Use this as the default.
 * 2. SentryErrorBoundary (utils/sentry.js) — Wraps Sentry SDK's ErrorBoundary
 *    for automatic error reporting + fallback. Used at app root (index.jsx).
 *    KEEP: Sentry integration requires their SDK's boundary.
 * 3. JobPortalErrorBoundary (Jobs/JobPortalErrorBoundary.jsx) — Jobs-specific
 *    fallback with job-relevant actions. KEEP: domain-specific UX is valid.
 * 4. AIErrorBoundary (common/AIErrorBoundary.jsx) — AI feature-specific with
 *    graceful degradation (shows non-AI fallback). KEEP: AI features need
 *    specialized fallback behavior.
 *
 * Pattern: Use ErrorBoundary as the default. Only create a specialized boundary
 * when the fallback UX needs to be domain-specific. All boundaries should:
 * - Log errors via logger.error()
 * - Show a actionable fallback (not just a blank screen)
 * - Offer retry/reload/navigation options
 * - Hide error details in production (dev-only stack traces)
 */
export class ErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false, error: null, errorInfo: null };
  }

  static getDerivedStateFromError(error) {
    return { hasError: true, error };
  }

  componentDidCatch(error, errorInfo) {
    this.setState({ errorInfo });
    logger.error('ErrorBoundary caught error:', error, errorInfo);
  }

  handleRetry = () => {
    this.setState({ hasError: false, error: null, errorInfo: null });
  };

  render() {
    if (this.state.hasError) {
      const { fallback } = this.props;
      if (fallback) {
        return fallback(this.state.error, this.handleRetry);
      }

      return (
        <div className="min-h-[400px] flex items-center justify-center p-6">
          <div className="max-w-md w-full text-center">
            <div className="w-16 h-16 bg-red-100 rounded-full flex items-center justify-center mx-auto mb-4">
              <AlertTriangle className="w-8 h-8 text-red-600" aria-hidden="true" />
            </div>
            <h2 className="text-xl font-semibold text-gray-900 mb-2">
              Something went wrong
            </h2>
            <p className="text-gray-600 mb-6">
              An unexpected error occurred. You can try again, or if the problem persists, contact support.
            </p>
            <div className="flex flex-col sm:flex-row gap-3 justify-center">
              <button
                onClick={this.handleRetry}
                className="inline-flex items-center justify-center gap-2 px-4 py-2
                           bg-ocean-600 text-white rounded-lg hover:bg-ocean-700
                           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500
                           transition-colors"
              >
                <RefreshCw className="w-4 h-4" />
                Try Again
              </button>
              <button
                onClick={() => window.location.reload()}
                className="inline-flex items-center justify-center gap-2 px-4 py-2
                           border border-gray-300 text-gray-700 rounded-lg hover:bg-gray-50
                           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500
                           transition-colors"
              >
                <RefreshCw className="w-4 h-4" />
                Reload Page
              </button>
              <Link
                to="/dashboard"
                className="inline-flex items-center justify-center gap-2 px-4 py-2
                           border border-gray-300 text-gray-700 rounded-lg hover:bg-gray-50
                           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500
                           transition-colors"
              >
                <Home className="w-4 h-4" />
                Go to Dashboard
              </Link>
            </div>
            {/* P1-SEC: Double-gate error details — require both NODE_ENV=development AND explicit env flag */}
            {process.env.NODE_ENV === 'development' && import.meta.env.VITE_SHOW_ERROR_DETAILS === 'true' && this.state.error && (
              <details className="mt-6 text-left">
                <summary className="cursor-pointer text-sm text-gray-500 hover:text-gray-700">
                  Error details (dev only)
                </summary>
                <pre className="mt-2 p-3 bg-gray-100 rounded-lg text-xs text-red-700 overflow-auto">
                  {this.state.error.toString()}\n{this.state.errorInfo?.componentStack}
                </pre>
              </details>
            )}
          </div>
        </div>
      );
    }

    return this.props.children;
  }
}

export default ErrorBoundary;

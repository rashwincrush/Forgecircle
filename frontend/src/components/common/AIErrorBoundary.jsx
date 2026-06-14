/**
 * @fileoverview AI Error Boundary
 * Catches errors in AI feature components and renders a safe fallback UI.
 * Prevents AI failures from crashing the entire page.
 * Personas: @SecurityAudit + @UIUXAudit + @QAEngineer
 */

import React from 'react';
import logger from '../../utils/logger';

class AIErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false, errorInfo: null };
  }

  static getDerivedStateFromError(error) {
    return { hasError: true };
  }

  componentDidCatch(error, errorInfo) {
    this.setState({ errorInfo });
    // Log safely — never send sensitive data to external services
    logger.error('[AIErrorBoundary] Caught error:', error, errorInfo);
  }

  handleRetry = () => {
    this.setState({ hasError: false, errorInfo: null });
  };

  render() {
    if (this.state.hasError) {
      return (
        <div className="rounded-lg border border-gray-200 bg-gray-50 p-4 text-sm text-gray-600">
          <p className="font-medium text-gray-800 mb-1">AI feature temporarily unavailable</p>
          <p className="mb-3">We encountered an issue loading this AI-powered feature. You can still use the rest of the app.</p>
          <button
            onClick={this.handleRetry}
            className="px-3 py-1.5 bg-indigo-50 text-indigo-700 rounded-md text-xs font-medium hover:bg-indigo-100 transition-colors focus:outline-none focus:ring-2 focus:ring-indigo-500"
            type="button"
          >
            Try again
          </button>
        </div>
      );
    }

    return this.props.children;
  }
}

export default AIErrorBoundary;

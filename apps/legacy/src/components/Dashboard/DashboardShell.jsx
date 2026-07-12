/**
 * DashboardShell — Reusable structure for role dashboards.
 * FC-UI-07: Establishes one consistent dashboard layout pattern.
 *
 * Structure:
 * - Role/context header with welcome + date
 * - Primary action area (1-3 CTAs)
 * - Attention/action queue (optional)
 * - Operational summary (optional)
 * - Recent activity / next steps (optional)
 *
 * Usage:
 * <DashboardShell
 *   breadcrumb="Employer Dashboard"
 *   title={`Welcome back, ${name}`}
 *   subtitle="Here's your hiring snapshot for today."
 *   primaryActions={[...]}
 *   loading={loading}
 *   error={error}
 *   onRetry={retryFn}
 * >
 *   {children}
 * </DashboardShell>
 */
import React from 'react';
import { Link } from 'react-router-dom';
import { ArrowRightIcon, ExclamationTriangleIcon } from '@heroicons/react/24/outline';

const PrimaryAction = ({ label, to, icon: Icon, onClick, variant = 'primary' }) => {
  const base = 'inline-flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-semibold transition-colors focus:outline-none focus:ring-2 focus:ring-offset-2';
  const variants = {
    primary: 'bg-ocean-600 text-white hover:bg-ocean-700 focus:ring-ocean-500',
    outline: 'border border-ocean-500 text-ocean-700 hover:bg-ocean-50 focus:ring-ocean-500',
    accent: 'bg-amber-500 text-white hover:bg-amber-600 focus:ring-amber-500',
  };

  if (to) {
    return (
      <Link to={to} className={`${base} ${variants[variant]}`}>
        {Icon && <Icon className="w-4 h-4" />}
        {label}
        <ArrowRightIcon className="w-4 h-4" />
      </Link>
    );
  }
  return (
    <button onClick={onClick} className={`${base} ${variants[variant]}`}>
      {Icon && <Icon className="w-4 h-4" />}
      {label}
      <ArrowRightIcon className="w-4 h-4" />
    </button>
  );
};

export default function DashboardShell({
  breadcrumb,
  title,
  subtitle,
  primaryActions = [],
  loading = false,
  error = null,
  onRetry,
  children,
}) {
  return (
    <div className="max-w-7xl mx-auto px-4 py-6 space-y-6">
      {/* Breadcrumb */}
      {breadcrumb && (
        <p className="text-sm text-gray-500">{breadcrumb}</p>
      )}

      {/* Header */}
      <div>
        <h1 className="text-3xl sm:text-4xl font-bold text-gray-900 tracking-tight">
          {title}
        </h1>
        {subtitle && (
          <p className="text-base text-gray-600 mt-2">{subtitle}</p>
        )}
      </div>

      {/* Primary actions */}
      {primaryActions.length > 0 && !loading && (
        <div className="flex flex-wrap gap-3">
          {primaryActions.map((action, i) => (
            <PrimaryAction key={i} {...action} />
          ))}
        </div>
      )}

      {/* Error banner */}
      {error && (
        <div className="rounded-lg border border-red-200 bg-red-50 p-4" role="alert">
          <div className="flex items-start justify-between gap-4">
            <div className="flex items-start gap-3">
              <ExclamationTriangleIcon className="h-5 w-5 text-red-500 flex-shrink-0 mt-0.5" />
              <div>
                <p className="text-sm font-medium text-red-800">{error.message || 'Failed to load dashboard data'}</p>
                <p className="text-xs text-red-600 mt-1">Please try again. If the problem persists, contact support.</p>
              </div>
            </div>
            {onRetry && (
              <button
                onClick={onRetry}
                className="flex-shrink-0 px-3 py-1.5 text-sm font-medium text-red-700 bg-red-100 hover:bg-red-200 rounded-lg transition-colors"
              >
                Retry
              </button>
            )}
          </div>
        </div>
      )}

      {/* Loading state */}
      {loading && (
        <div className="flex items-center justify-center py-12" role="status" aria-live="polite">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
          <span className="sr-only">Loading dashboard...</span>
        </div>
      )}

      {/* Dashboard content */}
      {!loading && children}
    </div>
  );
}

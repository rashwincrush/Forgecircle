import React from 'react';
import { Link } from 'react-router-dom';
import MentorshipTabs from './MentorshipTabs';
import MentorshipHub from './MentorshipHub';
import { ErrorBoundary } from '../shared/ErrorBoundary';
import { useAuth } from '../../contexts/AuthContext';

/**
 * Main layout shell for the mentorship module.
 * FC-UI-11: Admin link removed from header — now an "Administration" tab inside the hub.
 */
export default function MentorshipLayout() {
  const { isBlocked } = useAuth();
  if (isBlocked) {
    return (
      <div className="flex items-center justify-center min-h-[50vh] px-4">
        <div className="text-center max-w-md">
          <h2 className="text-lg font-semibold text-gray-900 mb-2">Access restricted</h2>
          <p className="text-sm text-gray-500">Your account is currently restricted. Please contact an administrator for assistance.</p>
        </div>
      </div>
    );
  }
  return (
    <div className="space-y-4">
      {/* Header */}
      <div className="bg-white border border-slate-200 rounded-xl shadow-sm">
        <div className="px-4 py-6 space-y-3">
          <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
            <div className="flex items-center gap-2">
              <div>
                <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1">Mentorship program</p>
                <h1 className="text-2xl font-bold text-slate-900">
                  Your mentorship workspace
                </h1>
              </div>
              <Link
                to="/mentorship/info"
                className="inline-flex items-center rounded-full bg-ocean-50 text-ocean-700 text-xs font-semibold px-2 py-1 border border-ocean-100 hover:bg-ocean-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
              >
                Info
              </Link>
            </div>
          </div>
          <p className="text-sm text-slate-600 max-w-2xl">
            Build meaningful career relationships with a clear path from first request to measurable progress.
          </p>
        </div>
      </div>

      {/* Tab Navigation */}
      <MentorshipTabs />

      {/* Hub Content */}
      <div className="py-6" role="tabpanel">
        <ErrorBoundary>
          <MentorshipHub />
        </ErrorBoundary>
      </div>
    </div>
  );
}

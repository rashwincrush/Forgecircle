import React from 'react';
import { Link } from 'react-router-dom';
import { ShieldExclamationIcon } from '@heroicons/react/24/outline';

/**
 * MFARequiredPage — Shown when a privileged platform role user
 * hasn't enrolled in MFA (aal2). Required for PO, PA, IO, CSM, AM.
 *
 * Eagle finding G17 fix: MFA enforcement for privileged platform roles.
 * Created 2026-08-05.
 */
export default function MFARequiredPage() {
  return (
    <div className="min-h-screen bg-slate-50 flex items-center justify-center px-4">
      <div className="max-w-md w-full">
        <div className="bg-white rounded-xl shadow-lg border border-slate-200 p-8 text-center">
          <div className="w-16 h-16 bg-amber-100 rounded-full flex items-center justify-center mx-auto mb-4">
            <ShieldExclamationIcon className="w-8 h-8 text-amber-600" aria-hidden="true" />
          </div>
          <h1 className="text-xl font-semibold text-gray-900 mb-2">MFA Required</h1>
          <p className="text-sm text-gray-800 mb-6">
            Your role requires multi-factor authentication (MFA) for security.
            Please enroll an authenticator app to continue accessing platform features.
          </p>
          <div className="space-y-3">
            <Link
              to="/profile/security"
              className="block w-full rounded-md bg-slate-800 px-4 py-2.5 text-sm font-medium text-white shadow-sm hover:bg-teal-700 focus:outline-none focus:ring-2 focus:ring-slate-500"
            >
              Set Up MFA Now
            </Link>
            <Link
              to="/login"
              className="block w-full rounded-md border border-slate-300 bg-white px-4 py-2.5 text-sm font-medium text-gray-800 shadow-sm hover:bg-gray-50"
            >
              Sign Out
            </Link>
          </div>
          <p className="text-xs text-gray-500 mt-6">
            This requirement protects privileged platform accounts from unauthorized access.
          </p>
        </div>
      </div>
    </div>
  );
}

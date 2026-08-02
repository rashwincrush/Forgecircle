/**
 * FeatureUnavailable — Reusable fallback when a feature flag is disabled
 * ForgeRouter V4 — @UIUXAudit + @QAEngineer
 * Date: 2026-06-16
 */

import React from 'react';
import { useNavigate } from 'react-router-dom';
import { LockClosedIcon } from '@heroicons/react/24/outline';

export default function FeatureUnavailable({ title = 'Feature Unavailable', message = 'This feature is currently disabled.', showUpgrade = false }) {
  const navigate = useNavigate();

  return (
    <div
      className="min-h-screen flex flex-col items-center justify-center bg-gradient-to-br from-ocean-50 to-ocean-100 p-6"
      role="alert"
      aria-live="polite"
    >
      <div className="max-w-md w-full px-6 py-8 bg-white shadow-md rounded-lg text-center">
        <LockClosedIcon className="mx-auto h-12 w-12 text-gray-400" aria-hidden="true" />
        <h2 className="mt-4 text-2xl font-bold text-gray-900">{title}</h2>
        <p className="mt-2 text-gray-600">{message}</p>
        <div className="mt-6 flex flex-col gap-3">
          <button
            type="button"
            onClick={() => navigate('/dashboard', { replace: true })}
            className="inline-flex justify-center items-center px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-ocean-500"
          >
            Return to Dashboard
          </button>
          {showUpgrade && (
            <button
              type="button"
              onClick={() => navigate('/pricing', { replace: true })}
              className="inline-flex justify-center items-center px-4 py-2 border border-ocean-600 rounded-md shadow-sm text-sm font-medium text-ocean-700 bg-white hover:bg-ocean-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-ocean-500"
            >
              View Plans
            </button>
          )}
        </div>
      </div>
    </div>
  );
}

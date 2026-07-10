/**
 * RequestAlumniStatusButton — APR-04
 *
 * A persistent button shown on the student's profile page when their
 * expected_graduation_year has passed. Allows them to request alumni
 * status upgrade without waiting for the auto-prompt.
 */

import React, { useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import { ArrowUpCircleIcon } from '@heroicons/react/24/outline';
import logger from '../../utils/logger';

export default function RequestAlumniStatusButton() {
  const { profile, getUserRole } = useAuth();
  const [submitting, setSubmitting] = useState(false);
  const [submitted, setSubmitted] = useState(false);
  const [error, setError] = useState('');

  if (!profile) return null;

  const role = (getUserRole?.() || profile?.role || '').toLowerCase();
  if (role !== 'student') return null;

  const expectedGradYear = profile?.expected_graduation_year;
  if (!expectedGradYear) return null;

  const currentYear = new Date().getFullYear();
  if (Number(expectedGradYear) >= currentYear) return null;

  const handleRequest = async () => {
    if (!profile?.id) return;
    setSubmitting(true);
    setError('');
    try {
      // Check if there's already a pending request
      const { data: existing } = await supabase
        .from('admin_worklist')
        .select('id, status')
        .eq('user_id', profile.id)
        .eq('request_type', 'role_upgrade')
        .eq('status', 'pending')
        .maybeSingle();

      if (existing) {
        setSubmitted(true);
        setError('You already have a pending alumni status request.');
        return;
      }

      const { error: insertError } = await supabase
        .from('admin_worklist')
        .insert({
          user_id: profile.id,
          request_type: 'role_upgrade',
          requested_role: 'alumni',
          status: 'pending',
          notes: `Student requested alumni conversion from profile page. Expected graduation year: ${expectedGradYear}.`,
        });

      if (insertError) {
        // Fallback to activity log
        logger.warn('admin_worklist insert failed, trying activity log:', insertError);
        const { error: logError } = await supabase
          .from('activity_logs')
          .insert({
            user_id: profile.id,
            action: 'alumni_conversion_request',
            meta: {
              current_role: 'student',
              requested_role: 'alumni',
              expected_graduation_year: expectedGradYear,
              source: 'profile_button',
            },
          });
        if (logError) throw logError;
      }

      setSubmitted(true);
    } catch (err) {
      logger.error('Alumni conversion request failed:', err);
      setError(err.message || 'Failed to submit request.');
    } finally {
      setSubmitting(false);
    }
  };

  if (submitted) {
    return (
      <div
        className="rounded-lg bg-green-50 border border-green-200 p-4"
        data-testid="alumni-status-requested"
        role="status"
      >
        <div className="flex items-center gap-2">
          <ArrowUpCircleIcon className="h-5 w-5 text-green-600" aria-hidden="true" />
          <p className="text-sm font-medium text-green-800">
            Alumni status request submitted!
          </p>
        </div>
        <p className="text-xs text-green-700 mt-1">
          An administrator will review your request. You'll be notified once your role is upgraded.
        </p>
      </div>
    );
  }

  return (
    <div
      className="rounded-lg bg-blue-50 border border-blue-200 p-4"
      data-testid="alumni-status-request-button"
    >
      <div className="flex items-start gap-3">
        <ArrowUpCircleIcon className="h-5 w-5 text-blue-600 flex-shrink-0 mt-0.5" aria-hidden="true" />
        <div className="flex-1">
          <p className="text-sm font-medium text-blue-900">
            You've graduated — upgrade to Alumni
          </p>
          <p className="text-xs text-blue-700 mt-1">
            Your expected graduation year ({expectedGradYear}) has passed. Upgrade to alumni status to post jobs, become a mentor, and access alumni-only features.
          </p>
          {error && (
            <p className="text-xs text-red-600 mt-1">{error}</p>
          )}
          <button
            onClick={handleRequest}
            disabled={submitting}
            className="mt-2 inline-flex items-center gap-1 px-3 py-1.5 text-sm font-medium text-white bg-blue-600 rounded-lg hover:bg-blue-700 disabled:opacity-50"
            data-testid="request-alumni-status-btn"
          >
            {submitting ? 'Submitting...' : 'Request Alumni Status'}
          </button>
        </div>
      </div>
    </div>
  );
}

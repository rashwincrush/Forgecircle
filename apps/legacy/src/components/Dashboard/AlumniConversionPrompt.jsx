import React, { useState, useEffect } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

/**
 * AlumniConversionPrompt — GRA-01
 *
 * On login, checks if a student's expected_graduation_year has passed.
 * If so, shows a modal prompting them to convert to alumni status.
 *
 * The conversion uses the existing `safe_change_user_role` RPC via
 * the `changeUserRole` utility, but since students can't self-change
 * role, this creates a worklist entry for admin approval instead.
 *
 * Dismissal is persisted in localStorage for 30 days to avoid nagging.
 */
const DISMISS_KEY = 'alumni_conversion_dismissed_until';
const DISMISS_DAYS = 30;

export default function AlumniConversionPrompt() {
  const { user, profile, getUserRole } = useAuth();
  const [show, setShow] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState('');
  const [success, setSuccess] = useState(false);

  useEffect(() => {
    if (!profile) return;

    const role = (getUserRole?.() || profile?.role || '').toLowerCase();
    if (role !== 'student') return;

    const expectedGradYear = profile?.expected_graduation_year;
    if (!expectedGradYear) return;

    const currentYear = new Date().getFullYear();
    if (Number(expectedGradYear) >= currentYear) return;

    // Check if dismissed recently
    try {
      const dismissedUntil = localStorage.getItem(DISMISS_KEY);
      if (dismissedUntil && new Date(dismissedUntil) > new Date()) {
        return;
      }
    } catch (e) {
      // Ignore localStorage errors
    }

    // Student has graduated — show conversion prompt
    setShow(true);
  }, [profile, getUserRole]);

  const handleDismiss = () => {
    const dismissUntil = new Date();
    dismissUntil.setDate(dismissUntil.getDate() + DISMISS_DAYS);
    try {
      localStorage.setItem(DISMISS_KEY, dismissUntil.toISOString());
    } catch (e) {
      // Ignore
    }
    setShow(false);
  };

  const handleRequestConversion = async () => {
    if (!user?.id) return;
    setSubmitting(true);
    setError('');
    try {
      // Insert a worklist entry for admin to approve the role change
      // Using the existing admin worklist / activity log mechanism
      const { error: insertError } = await supabase
        .from('admin_worklist')
        .insert({
          user_id: user.id,
          request_type: 'role_upgrade',
          requested_role: 'alumni',
          status: 'pending',
          notes: `Student requested alumni conversion. Expected graduation year: ${profile?.expected_graduation_year}. Auto-detected by system.`,
        });

      if (insertError) {
        // Fallback: try activity log if admin_worklist doesn't exist
        logger.warn('admin_worklist insert failed, trying activity log:', insertError);
        const { error: logError } = await supabase
          .from('activity_logs')
          .insert({
            user_id: user.id,
            action: 'alumni_conversion_request',
            meta: {
              current_role: 'student',
              requested_role: 'alumni',
              expected_graduation_year: profile?.expected_graduation_year,
              source: 'auto_prompt',
            },
          });

        if (logError) throw logError;
      }

      setSuccess(true);
      // Auto-dismiss after showing success message
      setTimeout(() => {
        handleDismiss();
      }, 3000);
    } catch (err) {
      logger.error('Alumni conversion request failed:', err);
      setError(err.message || 'Failed to submit request. Please contact your administrator.');
    } finally {
      setSubmitting(false);
    }
  };

  if (!show) return null;

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-50 p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby="alumni-conversion-title"
      data-testid="alumni-conversion-prompt"
    >
      <div className="bg-white rounded-2xl shadow-xl max-w-md w-full p-6">
        {success ? (
          <div className="text-center">
            <div className="mx-auto flex items-center justify-center h-12 w-12 rounded-full bg-green-100 mb-4">
              <svg className="h-6 w-6 text-green-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M5 13l4 4L19 7" />
              </svg>
            </div>
            <h3 id="alumni-conversion-title" className="text-lg font-semibold text-gray-900 mb-2">
              Request Submitted!
            </h3>
            <p className="text-sm text-gray-600">
              Your request to become an alumni has been sent to the administrator.
              You'll be notified once your role is upgraded.
            </p>
          </div>
        ) : (
          <>
            <div className="flex items-start gap-3 mb-4">
              <div className="flex-shrink-0">
                <div className="flex items-center justify-center h-10 w-10 rounded-full bg-blue-100">
                  <svg className="h-5 w-5 text-blue-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z" />
                  </svg>
                </div>
              </div>
              <div>
                <h3 id="alumni-conversion-title" className="text-lg font-semibold text-gray-900">
                  You've Graduated!
                </h3>
                <p className="text-sm text-gray-600 mt-1">
                  Your expected graduation year ({profile?.expected_graduation_year}) has passed.
                  Would you like to upgrade your account to Alumni status?
                </p>
              </div>
            </div>

            <div className="rounded-lg bg-blue-50 border border-blue-100 px-4 py-3 mb-4">
              <p className="text-xs text-blue-800 font-medium mb-1">As an Alumni, you'll be able to:</p>
              <ul className="text-xs text-blue-700 space-y-1 list-disc list-inside">
                <li>Post jobs and share referrals</li>
                <li>Become a mentor for current students</li>
                <li>Access the Alumni Giving portal</li>
                <li>Appear in the Alumni Directory</li>
                <li>Manage groups and communities</li>
              </ul>
            </div>

            {error && (
              <div className="mb-4 rounded-md bg-red-50 border border-red-200 px-3 py-2">
                <p className="text-sm text-red-700">{error}</p>
              </div>
            )}

            <div className="flex gap-3">
              <button
                onClick={handleDismiss}
                disabled={submitting}
                className="flex-1 px-4 py-2 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-lg hover:bg-gray-50 disabled:opacity-50 transition-colors"
              >
                Remind me later
              </button>
              <button
                onClick={handleRequestConversion}
                disabled={submitting}
                className="flex-1 px-4 py-2 text-sm font-medium text-white bg-blue-600 rounded-lg hover:bg-blue-700 disabled:opacity-50 transition-colors"
              >
                {submitting ? 'Submitting...' : 'Request Alumni Status'}
              </button>
            </div>
          </>
        )}
      </div>
    </div>
  );
}

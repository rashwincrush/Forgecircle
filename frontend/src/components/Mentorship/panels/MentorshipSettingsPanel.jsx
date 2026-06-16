import React, { useEffect, useState } from 'react';
import toast from 'react-hot-toast';
import { supabase } from '../../../utils/supabase';
import { useAuth } from '../../../contexts/AuthContext';
import { useFeatureFlags } from '../../../hooks/usePayments';
import { useToggleMentorAvailability } from '../../../hooks/useMentorshipMutations';
import logger from '../../../utils/logger';
import MentorRegistrationForm from '../MentorRegistrationForm';
import { useNavigate } from 'react-router-dom';

/**
 * Panel for mentorship settings (mentee goals and mentor profile).
 * Integrates MentorRegistrationForm for mentor mode.
 */
export default function MentorshipSettingsPanel({ mode }) {
  const isMenteeMode = mode === 'mentee';
  const isMentorMode = mode === 'mentor';
  const { user, profile, fetchUserProfile } = useAuth();
  const { data: featureFlags } = useFeatureFlags();
  const mentorshipEnabled = featureFlags?.mentorship_enabled === true;
  const isStudent = (profile?.role || '').toLowerCase() === 'student';
  const [isAvailable, setIsAvailable] = useState(false);
  const [loadingAvailability, setLoadingAvailability] = useState(true);
  const [isSaving, setIsSaving] = useState(false);
  const [mentorStatus, setMentorStatus] = useState(null);
  const [loadingMentorStatus, setLoadingMentorStatus] = useState(true);
  const toggleAvailabilityMutation = useToggleMentorAvailability();
  const navigate = useNavigate();

  // Read initial availability from profiles for the current user
  useEffect(() => {
    let isCancelled = false;

    const readAvailability = async () => {
      if (!user?.id) {
        setLoadingAvailability(false);
        return;
      }

      try {
        const { data, error } = await supabase
          .from('profiles')
          .select('is_available_for_mentorship')
          .eq('id', user.id)
          .maybeSingle();

        if (isCancelled) return;

        if (!error && data) {
          setIsAvailable(!!data.is_available_for_mentorship);
        } else if (
          profile &&
          typeof profile.is_available_for_mentorship === 'boolean'
        ) {
          setIsAvailable(!!profile.is_available_for_mentorship);
        }
      } finally {
        if (!isCancelled) {
          setLoadingAvailability(false);
        }
      }
    };

    readAvailability();

    return () => {
      isCancelled = true;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [user?.id, profile?.is_available_for_mentorship]);

  // Fetch mentor profile status for the default view
  useEffect(() => {
    let cancelled = false;
    const fetchMentorStatus = async () => {
      if (!user?.id || isMenteeMode || isMentorMode) {
        setLoadingMentorStatus(false);
        return;
      }
      try {
        const { data, error } = await supabase
          .from('mentors')
          .select('status')
          .eq('user_id', user.id)
          .maybeSingle();
        if (!cancelled) {
          if (!error && data) setMentorStatus(data.status);
        }
      } catch (err) {
        logger.error('Failed to load mentor status', err);
      } finally {
        if (!cancelled) setLoadingMentorStatus(false);
      }
    };
    fetchMentorStatus();
    return () => { cancelled = true; };
  }, [user?.id, isMenteeMode, isMentorMode]);

  const handleToggleAvailability = async (next) => {
    if (!user?.id) return;

    setIsSaving(true);
    const previous = isAvailable;
    setIsAvailable(next);

    try {
      await toggleAvailabilityMutation.mutateAsync(next);
      if (fetchUserProfile) {
        await fetchUserProfile(user.id);
      }
      toast.success('Availability updated');
    } catch (err) {
      logger.error('Failed to update availability', err);
      setIsAvailable(previous);
      toast.error('Failed to update availability');
    } finally {
      setIsSaving(false);
    }
  };

  const renderStudentRestrictionCard = () => (
    <div className="bg-white rounded-lg border border-red-100 p-6 shadow-sm">
      <div className="flex items-start gap-3">
        <div className="mt-1 text-red-500 text-xl">⚠️</div>
        <div>
          <h2 className="text-lg font-semibold text-red-700">Mentor access is limited to alumni & employers</h2>
          <p className="text-sm text-slate-600 mt-2">
            Student accounts can participate as mentees only. Once you graduate or your role is upgraded by the admin
            team, you’ll be able to submit a mentor profile for approval.
          </p>
        </div>
      </div>
    </div>
  );

  // If mentor mode, show the registration form
  if (isMentorMode) {
    if (isStudent) {
      return (
        <div className="space-y-6">
          {renderStudentRestrictionCard()}
        </div>
      );
    }

    return (
      <div className="space-y-6">
        <div className="bg-white rounded-lg border border-slate-200 p-6">
          <h2 className="text-xl font-bold text-slate-900">Mentor availability</h2>
          <p className="text-sm text-slate-600 mt-1">
            Control whether you are visible in the mentor directory and can receive new mentorship requests.
          </p>

          <div className="mt-4 flex items-center gap-3">
            {loadingAvailability ? (
              <div className="h-5 w-24 bg-slate-200 rounded animate-pulse" />
            ) : (
              <label className="flex items-center gap-2 cursor-pointer select-none">
                <input
                  type="checkbox"
                  className="h-5 w-10"
                  checked={isAvailable}
                  onChange={(e) => handleToggleAvailability(e.target.checked)}
                  disabled={isSaving || toggleAvailabilityMutation.isLoading}
                />
                <span className="text-sm font-medium">Accepting mentees</span>
              </label>
            )}
          </div>
          {!loadingAvailability && (
            <p className="text-xs text-slate-500 mt-1">
              {isAvailable
                ? "You’re visible in the mentor directory and can receive new requests."
                : "You’re hidden from the mentor directory and cannot receive new requests."}
            </p>
          )}
        </div>

        <MentorRegistrationForm />
      </div>
    );
  }

  // Mentee settings
  if (isMenteeMode) {
    return <MenteeSettingsPanel userId={user?.id} />;
  }

  if (!mentorshipEnabled) return null;

  // Default: show both options
  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-xl font-bold text-slate-900">Mentorship Settings</h2>
        <p className="text-sm text-slate-600 mt-1">
          Choose how you want to participate in the mentorship program
        </p>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-1 gap-6 max-w-xl">
        {/* Become a Mentor / Resubmit */}
        {!isStudent ? (
          <div className="bg-white rounded-lg border border-slate-200 p-6 hover:shadow-md transition-shadow">
            <div className="text-4xl mb-4">👨‍🏫</div>
            {loadingMentorStatus ? (
              <div className="h-24 bg-slate-100 rounded animate-pulse" />
            ) : mentorStatus === 'pending' ? (
              <>
                <h3 className="text-lg font-semibold text-slate-900 mb-2">Mentor Application Pending</h3>
                <p className="text-slate-600 mb-4">
                  Your mentor application is under review. You can update your profile while waiting.
                </p>
                <button
                  onClick={() => navigate('/mentorship?tab=settings&mode=mentor')}
                  data-testid="mentor-apply-btn"
                  className="inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 transition-colors"
                >
                  Edit mentor profile
                </button>
              </>
            ) : mentorStatus === 'rejected' ? (
              <>
                <h3 className="text-lg font-semibold text-slate-900 mb-2">Mentor Application Rejected</h3>
                <p className="text-slate-600 mb-4">
                  Your previous application was not approved. You can review and resubmit with updated information.
                </p>
                <button
                  onClick={() => navigate('/mentorship?tab=settings&mode=mentor')}
                  data-testid="mentor-apply-btn"
                  className="inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 transition-colors"
                >
                  Resubmit Application
                </button>
              </>
            ) : (
              <>
                <h3 className="text-lg font-semibold text-slate-900 mb-2">Become a Mentor</h3>
                <p className="text-slate-600 mb-4">
                  Share your experience and guide students or younger alumni
                </p>
                <button
                  onClick={() => navigate('/mentorship?tab=settings&mode=mentor')}
                  data-testid="mentor-apply-btn"
                  className="inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 transition-colors"
                >
                  Apply to be a Mentor
                </button>
              </>
            )}
          </div>
        ) : (
          renderStudentRestrictionCard()
        )}
      </div>
    </div>
  );
}

/**
 * Sub-panel for mentee-specific settings.
 * Shows current mentoring goals from the latest request,
 * and links to notification preferences.
 */
function MenteeSettingsPanel({ userId }) {
  const [latestGoals, setLatestGoals] = useState(null);
  const [goalsLoading, setGoalsLoading] = useState(true);

  useEffect(() => {
    let cancelled = false;
    const fetchLatestGoals = async () => {
      if (!userId) {
        setGoalsLoading(false);
        return;
      }
      try {
        const { data, error } = await supabase
          .from('mentorship_requests')
          .select('message, goals, status, created_at')
          .eq('mentee_id', userId)
          .order('created_at', { ascending: false })
          .limit(1)
          .maybeSingle();
        if (!cancelled) {
          if (!error) setLatestGoals(data);
        }
      } catch (err) {
        logger.error('Failed to load mentee goals', err);
      } finally {
        if (!cancelled) setGoalsLoading(false);
      }
    };
    fetchLatestGoals();
    return () => { cancelled = true; };
  }, [userId]);

  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-xl font-bold text-slate-900">Mentee Settings</h2>
        <p className="text-sm text-slate-600 mt-1">
          Manage your mentorship goals and preferences
        </p>
      </div>

      {/* Current Goals Card */}
      <div className="bg-white rounded-lg border border-slate-200 p-6">
        <h3 className="text-lg font-semibold text-slate-900 mb-4">
          Your Mentorship Goals
        </h3>
        {goalsLoading ? (
          <div className="space-y-2">
            <div className="h-4 bg-slate-200 rounded animate-pulse w-3/4" />
            <div className="h-4 bg-slate-200 rounded animate-pulse w-1/2" />
          </div>
        ) : latestGoals?.goals || latestGoals?.message ? (
          <div className="space-y-3">
            {latestGoals.goals && (
              <div>
                <p className="text-xs font-medium text-slate-500 uppercase tracking-wide">Goals</p>
                <p className="text-sm text-slate-800 mt-1 whitespace-pre-wrap">{latestGoals.goals}</p>
              </div>
            )}
            {latestGoals.message && (
              <div>
                <p className="text-xs font-medium text-slate-500 uppercase tracking-wide">Message to Mentor</p>
                <p className="text-sm text-slate-800 mt-1 whitespace-pre-wrap">{latestGoals.message}</p>
              </div>
            )}
            <p className="text-xs text-slate-500 mt-2">
              From your {latestGoals.status} request · {new Date(latestGoals.created_at).toLocaleDateString()}
            </p>
          </div>
        ) : (
          <div className="text-slate-600 text-sm">
            <p>You have not submitted any mentorship goals yet.</p>
            <p className="mt-1">
              When you send a request to a mentor, your goals and message will appear here.
            </p>
          </div>
        )}
      </div>

      {/* Notification Preferences Link */}
      <div className="bg-white rounded-lg border border-slate-200 p-6">
        <h3 className="text-lg font-semibold text-slate-900 mb-2">
          Notification Preferences
        </h3>
        <p className="text-sm text-slate-600 mb-4">
          Control how you receive mentorship-related notifications.
        </p>
        <a
          href="/settings/notifications"
          className="inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 transition-colors"
        >
          Open Notification Settings
        </a>
      </div>
    </div>
  );
}

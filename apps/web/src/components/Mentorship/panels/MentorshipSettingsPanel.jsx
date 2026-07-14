import React, { useEffect, useState } from 'react';
import toast from 'react-hot-toast';
import { supabase } from '../../../utils/supabase';
import { useAuth } from '../../../contexts/AuthContext';
import { useFeatureFlag } from '../../../hooks/useFeatureFlag';
import { useToggleMentorAvailability } from '../../../hooks/useMentorshipMutations';
import logger from '../../../utils/logger';
import MentorRegistrationForm from '../MentorRegistrationForm';
import MenteeRegistrationForm from '../MenteeRegistrationForm';
import { useNavigate } from 'react-router-dom';

/**
 * FC-UI-11: Mentorship Profile panel.
 * Renders mentee registration form (mentee mode) or mentor registration form (mentor mode).
 * Default mode shows both options for dual-capability users.
 */
export default function MentorshipSettingsPanel({ mode }) {
  const isMenteeMode = mode === 'mentee';
  const isMentorMode = mode === 'mentor';
  const { user, profile, fetchUserProfile } = useAuth();
  const mentorshipEnabled = useFeatureFlag('mentorship_enabled');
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
        {/* Header — prototype eyebrow + section copy pattern */}
        <div className="flex items-start justify-between gap-3">
          <div>
            <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1.5">Mentor registration</p>
            <h2 className="text-xl font-bold text-slate-900">Set up your mentor profile</h2>
            <p className="text-sm text-slate-600 mt-1 max-w-2xl">
              Tell members what you can help with, how you prefer to work, and how much capacity you have.
            </p>
          </div>
          <span className="inline-flex items-center rounded-full bg-amber-50 px-2.5 py-1 text-xs font-bold text-amber-700 whitespace-nowrap">
            {mentorStatus === 'approved' ? 'Approved' : 'Draft'}
          </span>
        </div>

        <div className="bg-white rounded-lg border border-slate-200 p-6">
          <h2 className="text-lg font-bold text-slate-900">Mentor availability</h2>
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

  // Mentee settings — render full mentee registration form
  if (isMenteeMode) {
    return (
      <div className="space-y-6">
        {/* Header — prototype eyebrow + section copy pattern */}
        <div className="flex items-start justify-between gap-3">
          <div>
            <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1.5">Mentee registration</p>
            <h2 className="text-xl font-bold text-slate-900">Build your mentee profile</h2>
            <p className="text-sm text-slate-600 mt-1 max-w-2xl">
              A specific goal helps mentors decide if they are the right fit.
            </p>
          </div>
          <span className="inline-flex items-center rounded-full bg-emerald-50 px-2.5 py-1 text-xs font-bold text-emerald-700 whitespace-nowrap">
            Approved
          </span>
        </div>
        <MenteeRegistrationForm />
      </div>
    );
  }

  if (!mentorshipEnabled) return null;

  // Default: show both options (mentee profile + mentor profile)
  return (
    <div className="space-y-6">
      <div>
        <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1.5">Mentorship profile</p>
        <h2 className="text-xl font-bold text-slate-900">Choose how you want to participate</h2>
        <p className="text-sm text-slate-600 mt-1 max-w-2xl">
          Set up your mentor profile, mentee profile, or both. Your profiles are reviewed before they appear in discovery.
        </p>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-6 max-w-3xl">
        {/* Mentee Profile / Registration */}
        <div className="bg-white rounded-lg border border-slate-200 p-6 hover:shadow-md transition-shadow">
          <div className="text-4xl mb-4">🎓</div>
          <h3 className="text-lg font-semibold text-slate-900 mb-2">
            {isStudent ? 'Mentee Profile' : 'Mentee Registration / Interests'}
          </h3>
          <p className="text-slate-600 mb-4">
            {isStudent
              ? 'Share your learning goals, career direction, and areas of interest to find the right mentor.'
              : 'Opt in as a mentee. Share your learning goals and interests.'}
          </p>
          <button
            onClick={() => navigate('/mentorship?tab=profile&mode=mentee')}
            data-testid="mentee-profile-btn"
            className="inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-semibold text-white bg-ocean-600 hover:bg-ocean-700 transition-colors"
          >
            {isStudent ? 'Edit Mentee Profile' : 'Set Up Mentee Profile'}
          </button>
        </div>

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
                  onClick={() => navigate('/mentorship?tab=profile&mode=mentor')}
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
                  onClick={() => navigate('/mentorship?tab=profile&mode=mentor')}
                  data-testid="mentor-apply-btn"
                  className="inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 transition-colors"
                >
                  Resubmit Application
                </button>
              </>
            ) : (
              <>
                <h3 className="text-lg font-semibold text-slate-900 mb-2">Mentor Registration / Offering</h3>
                <p className="text-slate-600 mb-4">
                  Share your experience and guide students or younger alumni
                </p>
                <button
                  onClick={() => navigate('/mentorship?tab=profile&mode=mentor')}
                  data-testid="mentor-apply-btn"
                  className="inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 transition-colors"
                >
                  Apply to be a Mentor
                </button>
              </>
            )}
          </div>
        ) : (
          <div className="bg-white rounded-lg border border-slate-200 p-6">
            {renderStudentRestrictionCard()}
          </div>
        )}
      </div>
    </div>
  );
}

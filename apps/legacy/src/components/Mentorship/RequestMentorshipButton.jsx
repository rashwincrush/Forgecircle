import React, { useState } from 'react';
import { useApproval } from '../../hooks/useApproval';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import toast from 'react-hot-toast';
import { useCreateMentorshipRequest } from '../../hooks/useMentorshipMutations';
import { sendMentorshipNotification } from '../../utils/emailService';
import { notifyMentorshipRequestCreated } from '../../api/mentorshipApi';
import { CheckCircleIcon, ClockIcon, UserPlusIcon, XMarkIcon } from '@heroicons/react/24/outline';
import { Loader2 } from 'lucide-react';

export default function RequestMentorshipButton({
  mentorId,
  disabled = false,
  requested = false,
  requestStatus = null,
  disabledReason,
  onSuccess,
}) {
  const mentorshipEnabled = useFeatureFlag('mentorship_enabled');
  const { loading, isApprovedMentee } = useApproval();
  const [busy, setBusy] = useState(false);
  const [success, setSuccess] = useState(false);
  const [showModal, setShowModal] = useState(false);
  const [message, setMessage] = useState('');
  const [goals, setGoals] = useState('');
  const { user } = useAuth();
  const createMutation = useCreateMentorshipRequest();

  const isOwnerMentor = !!user && !!mentorId && user.id === mentorId;

  // MEN-01: Open context modal instead of immediately requesting
  const onClick = () => {
    if (!isApprovedMentee) {
      toast.error('Your profile is not approved. Kindly contact administrator.');
      return;
    }
    if (requested) return;
    if (isOwnerMentor) {
      toast.error("You can't join your own mentorship as a mentee.");
      return;
    }
    setShowModal(true);
  };

  const handleSubmit = async () => {
    if (!message.trim()) {
      toast.error('Please add a brief message explaining why you want mentorship.');
      return;
    }
    try {
      setBusy(true);
      // MEN-01: Pass message and goals as context
      await createMutation.mutateAsync({ mentorId, message: message.trim(), goals: goals.trim() || undefined });

      // Send email notification to mentor
      try {
        await sendMentorshipNotification(mentorId, user?.id, 'request');
      } catch (emailErr) {
        // Email failed but don't block the flow
      }

      // MEN-02: Send in-app notification to mentor
      const menteeName = user?.user_metadata?.full_name || user?.email || 'A student';
      notifyMentorshipRequestCreated(mentorId, menteeName).catch(() => {});

      setSuccess(true);
      setShowModal(false);
      setMessage('');
      setGoals('');
      toast.success('Mentorship request sent! The mentor will review your request.');

      window.dispatchEvent(
        new CustomEvent('mentorship:request:created', {
          detail: { mentorId, menteeId: user?.id },
        })
      );
      if (typeof onSuccess === 'function') {
        onSuccess({ mentorId, menteeId: user?.id });
      }

      setTimeout(() => setSuccess(false), 2000);
    } catch (err) {
      // Error toasts are already handled inside the mutation via mapMentorshipError
    } finally {
      setBusy(false);
    }
  };

  const activeStatus = requestStatus || (requested ? 'pending' : null);
  const hasOpenRequest = activeStatus === 'pending' || activeStatus === 'accepted';
  const isDisabled = loading || busy || !isApprovedMentee || !!disabled || hasOpenRequest;

  // Determine button label for accessibility
  const getAriaLabel = () => {
    if (isOwnerMentor) return 'You are the mentor for this program';
    if (activeStatus === 'accepted') return 'Mentorship request accepted';
    if (activeStatus === 'pending') return 'Mentorship request pending review';
    if (!isApprovedMentee) return 'Your profile must be approved to request mentorship';
    if (disabled && disabledReason) return disabledReason;
    if (disabled) return 'This mentor is not accepting requests right now';
    if (busy) return 'Sending mentorship request';
    return 'Request mentorship from this mentor';
  };

  // Owner mentor badge
  if (isOwnerMentor) {
    return (
      <div
        className="inline-flex items-center rounded-full bg-emerald-50 text-emerald-700 px-3 py-1.5 text-xs font-semibold"
        role="status"
      >
        <CheckCircleIcon className="w-4 h-4 mr-1.5" aria-hidden="true" />
        <span>You are the mentor</span>
      </div>
    );
  }

  // Accepted status badge
  if (activeStatus === 'accepted') {
    return (
      <div
        className="inline-flex items-center rounded-lg bg-emerald-100 text-emerald-800 px-4 py-2 text-sm font-semibold"
        role="status"
        aria-label="Mentorship request accepted"
      >
        <CheckCircleIcon className="w-4 h-4 mr-2" aria-hidden="true" />
        <span>Request Accepted</span>
      </div>
    );
  }

  // Pending status badge
  if (activeStatus === 'pending') {
    return (
      <div
        className="inline-flex items-center rounded-lg bg-amber-100 text-amber-800 px-4 py-2 text-sm font-semibold"
        role="status"
        aria-label="Mentorship request pending review"
      >
        <ClockIcon className="w-4 h-4 mr-2" aria-hidden="true" />
        <span>Request Pending</span>
      </div>
    );
  }

  if (!mentorshipEnabled) return null;

  // MEN-01: Context modal for mentorship request (rendered before button)
  if (showModal) {
    return (
      <div
        className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-50 p-4"
        role="dialog"
        aria-modal="true"
        aria-labelledby="mentorship-request-modal-title"
        data-testid="mentorship-request-modal"
      >
        <div className="bg-white rounded-2xl shadow-xl max-w-md w-full p-6">
          <div className="flex items-start justify-between mb-4">
            <div>
              <h3 id="mentorship-request-modal-title" className="text-lg font-semibold text-gray-900">
                Request Mentorship
              </h3>
              <p className="text-sm text-gray-600 mt-1">
                Add a personal message to help the mentor understand your goals.
              </p>
            </div>
            <button
              onClick={() => !busy && setShowModal(false)}
              disabled={busy}
              className="text-gray-400 hover:text-gray-600 disabled:opacity-50"
              aria-label="Close"
            >
              <XMarkIcon className="h-5 w-5" />
            </button>
          </div>

          <div className="space-y-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Why do you want mentorship? <span className="text-red-500">*</span>
              </label>
              <textarea
                value={message}
                onChange={(e) => setMessage(e.target.value)}
                rows={3}
                maxLength={2000}
                placeholder="e.g. I'm a final-year student interested in software engineering and would love guidance on career paths, interview prep, and industry trends."
                className="w-full rounded-lg border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
                data-testid="mentorship-request-message"
                disabled={busy}
              />
              <p className="text-xs text-gray-500 mt-1">{message.length}/2000</p>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Specific goals (optional)
              </label>
              <textarea
                value={goals}
                onChange={(e) => setGoals(e.target.value)}
                rows={2}
                maxLength={1000}
                placeholder="e.g. Prepare for product-based company interviews, build a strong resume, understand startup vs MNC culture."
                className="w-full rounded-lg border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
                data-testid="mentorship-request-goals"
                disabled={busy}
              />
            </div>
          </div>

          <div className="flex gap-3 mt-6">
            <button
              onClick={() => setShowModal(false)}
              disabled={busy}
              className="flex-1 px-4 py-2 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-lg hover:bg-gray-50 disabled:opacity-50"
            >
              Cancel
            </button>
            <button
              onClick={handleSubmit}
              disabled={busy || !message.trim()}
              className="flex-1 px-4 py-2 text-sm font-medium text-white bg-ocean-500 rounded-lg hover:bg-ocean-600 disabled:opacity-50"
              data-testid="mentorship-request-submit"
            >
              {busy ? (
                <span className="inline-flex items-center gap-2">
                  <Loader2 className="w-4 h-4 animate-spin" />
                  Sending…
                </span>
              ) : (
                'Send Request'
              )}
            </button>
          </div>
        </div>
      </div>
    );
  }

  // Request button
  return (
    <button
      type="button"
      onClick={onClick}
      disabled={isDisabled}
      aria-label={getAriaLabel()}
      aria-busy={busy}
      aria-disabled={isDisabled}
      title={
        !isApprovedMentee
          ? 'Your profile is not approved. Kindly contact administrator.'
          : disabled && disabledReason
            ? disabledReason
            : disabled
              ? "This mentor isn't accepting requests right now."
              : undefined
      }
      className={`
        inline-flex items-center justify-center gap-2 tap-target
        rounded-lg px-4 py-2.5 text-sm font-semibold
        transition-all duration-fast
        ${success
          ? 'bg-emerald-500 text-white'
          : 'bg-ocean-500 text-white hover:bg-ocean-600'
        }
        focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2
        disabled:opacity-60 disabled:cursor-not-allowed disabled:hover:bg-ocean-500
        active:scale-[0.98]
      `}
    >
      {busy ? (
        <>
          <Loader2 className="w-4 h-4 animate-spin" aria-hidden="true" />
          <span>Sending…</span>
        </>
      ) : success ? (
        <>
          <CheckCircleIcon className="w-4 h-4" aria-hidden="true" />
          <span>Request Sent!</span>
        </>
      ) : (
        <>
          <UserPlusIcon className="w-4 h-4" aria-hidden="true" />
          <span>Request Mentorship</span>
        </>
      )}
    </button>
  );
}

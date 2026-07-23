import React, { useState, useEffect, useRef } from 'react';
import { useNavigate } from 'react-router-dom';
import { useOpenMentorshipChat } from '../../../hooks/useOpenMentorshipChat';
import { formatDistanceToNow } from 'date-fns';
import clsx from 'clsx';
import { toast } from 'react-hot-toast';
import logger from '../../../utils/logger';
import { MENTORSHIP_COPY } from '../../../constants/mentorshipCopy';
import MentorshipStatusChip from '../MentorshipStatusChip';
import {
  endMentorshipRelationship,
  fullDisconnectFromUser,
  cancelMentorshipSession,
} from '../../../api/mentorshipApi';
import { mapMentorshipError } from '../../../services/mentorship';
import { VideoCameraIcon, CalendarIcon, CheckCircleIcon, PlusIcon, InformationCircleIcon } from '@heroicons/react/24/outline';
import ScheduleVideoSessionModal from '../ScheduleVideoSessionModal';
import SessionDetails from '../SessionDetails';
import { supabase } from '../../../utils/supabase';
import { trapFocus } from '../../../utils/a11y';

/**
 * Card component for mentorship relationships (active and past).
 * Shows different UI based on whether user is mentee or mentor.
 *
 * @param {Object} props
 * @param {'mentee'|'mentor'} props.role - User's role in this relationship
 * @param {Object} props.otherUser - The other user in the relationship
 * @param {string} props.status - Relationship status (active, completed, terminated)
 * @param {string} props.relationshipId - Relationship ID
 * @param {string} [props.startedAt] - When relationship started
 * @param {string} [props.endedAt] - When relationship ended
 * @param {boolean} [props.hasMessages] - Whether there are messages in DM
 * @param {Function} [props.onEndMentorship] - Handler for ending mentorship
 * @param {boolean} [props.highlighted] - Whether to highlight this card
 */
export default function MentorshipRelationshipCard({
  role,
  otherUser,
  status,
  relationshipId,
  requestId = null,
  startedAt,
  endedAt,
  hasMessages = false,
  onEndMentorship,
  onScheduleSuccess = null,
  highlighted = false,
  videoMeetingLink = null,
  scheduledStartTime = null,
  scheduledEndTime = null,
  isVideoSessionScheduled = false,
}) {
  const navigate = useNavigate();
  const { openChat, loadingId } = useOpenMentorshipChat();
  const buttonCopy = MENTORSHIP_COPY.buttons;
  const [showMenu, setShowMenu] = useState(false);
  const [isEnding, setIsEnding] = useState(false);
  const [showScheduleModal, setShowScheduleModal] = useState(false);
  const [isEndDialogOpen, setIsEndDialogOpen] = useState(false);
  const [alsoDisconnect, setAlsoDisconnect] = useState(false);
  const [endReason, setEndReason] = useState('');
  const [sessionDetailsOpen, setSessionDetailsOpen] = useState(false);
  const [sessionHistory, setSessionHistory] = useState(null);
  const [isCancelDialogOpen, setIsCancelDialogOpen] = useState(false);
  const [cancelReason, setCancelReason] = useState('');
  const [isCancelling, setIsCancelling] = useState(false);
  const [showHistory, setShowHistory] = useState(false);
  const [historyList, setHistoryList] = useState([]);
  const [historyLoading, setHistoryLoading] = useState(false);

  const handleScheduleSuccess = () => {
    setShowScheduleModal(false);
    if (onScheduleSuccess) {
      onScheduleSuccess();
    }
  };

  const handleOpenSessionDetails = async () => {
    if (!requestId) return;

    try {
      // Fetch session history if exists
      const { data, error } = await supabase
        .from('sessions_history')
        .select('id, mentorship_request_id, session_date, duration_minutes, notes, status, created_at')
        .eq('mentorship_request_id', requestId)
        .maybeSingle();

      if (error && error.code !== 'PGRST116') throw error;

      setSessionHistory(data);
      setSessionDetailsOpen(true);
    } catch (err) {
      logger.error('Error fetching session history:', err);
      setSessionHistory(null);
      setSessionDetailsOpen(true);
    }
  };

  const handleCloseSessionDetails = () => {
    setSessionDetailsOpen(false);
    setSessionHistory(null);
    if (onScheduleSuccess) {
      onScheduleSuccess(); // Refresh the card data
    }
  };

  const handleToggleHistory = async () => {
    if (showHistory) {
      setShowHistory(false);
      return;
    }
    if (!relationshipId) {
      setShowHistory(true);
      return;
    }
    setHistoryLoading(true);
    try {
      // P2-1: Try enriched mentorship session history RPC (notes, goals, feedback)
      // Fallback to legacy sessions_history query if RPC not yet deployed
      let data = null;
      let rpcError = null;
      try {
        const result = await supabase.rpc('get_mentorship_session_history', {
          p_relationship_id: relationshipId
        });
        data = result.data;
        rpcError = result.error;
      } catch (e) {
        rpcError = e;
      }

      if (rpcError || !data) {
        // Fallback: legacy sessions_history query
        const fallback = await supabase
          .from('sessions_history')
          .select('id, mentorship_request_id, session_date, duration_minutes, notes, status, created_at')
          .or(`mentorship_request_id.eq.${relationshipId},mentor_id.eq.${otherUser?.id}`)
          .order('created_at', { ascending: false });
        if (fallback.error && fallback.error.code !== 'PGRST116') throw fallback.error;
        data = fallback.data || [];
      }

      // Normalize to legacy shape for backward-compat rendering
      const normalized = (data || []).map((s) => ({
        id: s.session_id || s.id,
        scheduled_start_time: s.scheduled_at || s.scheduled_time || s.scheduled_start_time,
        session_status: s.status || s.session_status,
        duration_minutes: s.duration_minutes,
        mentor_rating: s.rating || s.mentor_rating,
        mentor_notes: s.mentor_notes,
        goals: s.goals,
        feedback_text: s.feedback_text,
        created_at: s.scheduled_at || s.created_at,
      }));
      setHistoryList(normalized);
    } catch (err) {
      logger.error('Error fetching session history list:', err);
      setHistoryList([]);
    } finally {
      setHistoryLoading(false);
      setShowHistory(true);
    }
  };

  const formatSessionTime = (iso) => {
    if (!iso) return 'Not scheduled';
    const d = new Date(iso);
    return d.toLocaleString('en-US', {
      weekday: 'short', month: 'short', day: 'numeric',
      hour: '2-digit', minute: '2-digit',
    });
  };

  const isSessionPast = scheduledEndTime ? new Date(scheduledEndTime) < new Date() : false;

  const isActive = status === 'active';
  const isCompleted = status === 'completed';
  const isEnded = status === 'ended_by_mentor' || status === 'ended_by_mentee' || status === 'ended_by_system';

  const isMentee = role === 'mentee';

  // Status chip via shared component
  const getStatusChip = () => {
    if (isActive || isCompleted || isEnded) {
      return <MentorshipStatusChip type="relationship" status={status} />;
    }
    return null;
  };

  const getRoleChip = () => {
    if (isMentee) {
      return (
        <span className="inline-flex items-center rounded-full bg-sky-100 px-2.5 py-0.5 text-xs font-semibold text-slate-900">
          Your Mentor
        </span>
      );
    }
    return (
      <span className="inline-flex items-center rounded-full bg-purple-100 px-2.5 py-0.5 text-xs font-semibold text-purple-800">
        Your Mentee
      </span>
    );
  };

  const handleNameClick = () => {
    if (!otherUser?.id) return;

    if (isMentee) {
      // Viewer is mentee, otherUser is mentor → mentorship profile
      navigate(`/mentorship/mentor/${otherUser.id}`);
    } else {
      // Viewer is mentor, otherUser is mentee → standard alumni profile
      navigate(`/profile/${otherUser.id}`);
    }
  };

  const handleOpenChat = async () => {
    if (!relationshipId) return;

    const result = await openChat(relationshipId);
    if (result && result.message) {
      toast.error(result.message);
    }
  };

  const handleEndMentorship = async () => {
    if (!otherUser?.id) {
      toast.error('Unable to end mentorship: user information missing');
      return;
    }

    if (!endReason.trim()) {
      toast.error('Please provide a reason for ending this mentorship.');
      return;
    }

    setIsEnding(true);
    try {
      if (alsoDisconnect) {
        await fullDisconnectFromUser(otherUser.id, endReason.trim());
      } else {
        await endMentorshipRelationship(relationshipId, endReason.trim());
      }

      toast.success('Mentorship ended');

      // Trigger parent refetch
      if (onEndMentorship) {
        onEndMentorship();
      }

      setIsEndDialogOpen(false);
      setAlsoDisconnect(false);
      setEndReason('');
      setShowMenu(false);
    } catch (error) {
      logger.error('Error ending mentorship:', error);
      const { message } = mapMentorshipError(error);
      if (message === 'ALREADY_ENDED') {
        toast.success('Mentorship ended');
      } else {
        toast.error(message || 'Something went wrong. Please try again.');
      }
    } finally {
      setIsEnding(false);
    }
  };

  const handleCancelSession = async () => {
    if (!requestId) {
      toast.error('Unable to cancel session: request ID missing');
      return;
    }

    if (!cancelReason.trim() || cancelReason.trim().length < 10) {
      toast.error('Please provide a detailed cancellation reason (minimum 10 characters).');
      return;
    }

    setIsCancelling(true);
    try {
      await cancelMentorshipSession(requestId, cancelReason.trim());
      toast.success('Session cancelled successfully');

      if (onScheduleSuccess) {
        onScheduleSuccess();
      }

      setIsCancelDialogOpen(false);
      setCancelReason('');
      setShowMenu(false);
    } catch (error) {
      logger.error('Error cancelling session:', error);
      const { message } = mapMentorshipError(error);
      toast.error(message || 'Failed to cancel session. Please try again.');
    } finally {
      setIsCancelling(false);
    }
  };

  return (
    <div
      className={clsx(
        'border rounded-xl p-4 bg-white shadow-sm',
        'flex flex-col sm:flex-row sm:items-center gap-4',
        'transition-all duration-200',
        highlighted && 'ring-2 ring-blue-500 ring-offset-2',
        'hover:shadow-md',
        !isActive && 'opacity-75'
      )}
    >
      {/* User Info */}
      <div className="flex items-start gap-3 flex-1 min-w-0">
        {/* Avatar */}
        <div className="flex-shrink-0">
          {otherUser?.avatar_url ? (
            <img
              src={otherUser.avatar_url}
              alt={otherUser.full_name || otherUser.name || 'User avatar'}
              className="w-12 h-12 rounded-full object-cover"
            />
          ) : (
            <div className="w-12 h-12 rounded-full bg-slate-200 flex items-center justify-center">
              <span className="text-slate-600 font-semibold text-lg">
                {(otherUser?.full_name || otherUser?.name || '?')[0].toUpperCase()}
              </span>
            </div>
          )}
        </div>

        {/* Details */}
        <div className="flex-1 min-w-0">
          <div className="flex items-center gap-2 flex-wrap mb-1">
            <button
              type="button"
              onClick={handleNameClick}
              className="text-left text-base font-semibold text-slate-900 truncate hover:underline focus:outline-none focus:ring-2 focus:ring-blue-400 focus:ring-offset-2 rounded"
            >
              {otherUser?.full_name || otherUser?.name || 'Unknown User'}
            </button>
            {getRoleChip()}
            {getStatusChip()}
          </div>

          {otherUser?.current_job_title && (
            <p className="text-sm text-slate-700 truncate">
              {otherUser.current_job_title}
              {otherUser.company_name && ` at ${otherUser.company_name}`}
            </p>
          )}

          <p className="text-xs text-slate-800 mt-1">
            {isActive && startedAt && `Started ${formatDistanceToNow(new Date(startedAt), { addSuffix: true })}`}
            {!isActive && endedAt && `Ended ${formatDistanceToNow(new Date(endedAt), { addSuffix: true })}`}
          </p>

          {/* Scheduled Meeting Time */}
          {scheduledStartTime && (
            <div className="mt-2 flex items-center gap-1.5 text-xs text-slate-600">
              <span className="text-sm">📅</span>
              <span className="font-medium">Meeting:</span>
              <span>
                {new Date(scheduledStartTime).toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric' })} ·
                {new Date(scheduledStartTime).toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' })} –
                {scheduledEndTime && new Date(scheduledEndTime).toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' })}
              </span>
              <button
                onClick={handleOpenSessionDetails}
                className="ml-1 text-blue-600 hover:text-blue-700"
                title="View session details"
              >
                <InformationCircleIcon className="w-4 h-4" />
              </button>
            </div>
          )}

          {/* Join Video Meeting Button (active relationships only) */}
          {isActive && videoMeetingLink && (
            <div className="mt-2">
              <a
                href={videoMeetingLink}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1.5 text-xs font-semibold text-white bg-green-600 hover:bg-green-700 px-3 py-1.5 rounded-md transition-colors"
              >
                <VideoCameraIcon className="w-3.5 h-3.5" />
                Join Video Meeting
              </a>
            </div>
          )}

          {/* Feedback CTA: visible when session is scheduled and past, or always for completed sessions */}
          {isActive && isVideoSessionScheduled && (
            <div className="mt-2">
              <button
                onClick={handleOpenSessionDetails}
                className="inline-flex items-center gap-1.5 text-xs font-semibold text-blue-700 bg-blue-50 hover:bg-blue-100 px-3 py-1.5 rounded-md transition-colors"
                title="View session details and submit feedback"
              >
                <CheckCircleIcon className="w-3.5 h-3.5" />
                {isSessionPast ? 'Give Feedback' : 'View Session Details'}
              </button>
            </div>
          )}

          {/* Past relationships: show meeting time as read-only */}
          {!isActive && scheduledStartTime && (
            <div className="mt-2 text-xs text-slate-500">
              Meeting was scheduled for {new Date(scheduledStartTime).toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric' })}
            </div>
          )}

          {/* GAP 6 FIX: Progress Tracking */}
          {isActive && <MentorshipProgress relationshipId={relationshipId} role={role} />}
        </div>
      </div>

      {/* Actions */}
      <div className="flex items-center gap-2 flex-shrink-0">
        {/* Primary CTA: Open Chat */}
        <button
          onClick={handleOpenChat}
          disabled={loadingId === relationshipId || !relationshipId}
          className="inline-flex items-center justify-center rounded-md px-3 py-1.5 text-sm font-semibold text-white bg-blue-900 hover:bg-blue-950 disabled:opacity-60 disabled:cursor-not-allowed transition-colors min-h-[36px]"
        >
          {loadingId === relationshipId
            ? buttonCopy.chat.opening
            : hasMessages
              ? buttonCopy.chat.openChat
              : buttonCopy.chat.sendFirstMessage}
        </button>

        {/* Schedule Meeting Button (active relationships only) */}
        {isActive && (
          <button
            onClick={() => setShowScheduleModal(true)}
            className="inline-flex items-center justify-center rounded-md px-3 py-1.5 text-sm font-semibold text-white bg-green-600 hover:bg-green-700 transition-colors min-h-[36px]"
          >
            <CalendarIcon className="w-4 h-4 mr-1" />
            {scheduledStartTime ? 'Reschedule' : 'Schedule Meeting'}
          </button>
        )}

        {/* Session History Toggle */}
        <button
          onClick={handleToggleHistory}
          className="inline-flex items-center justify-center rounded-md px-3 py-1.5 text-sm font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 transition-colors min-h-[36px]"
        >
          {showHistory ? 'Hide History' : 'Session History'}
        </button>

        {/* Menu for Active Relationships */}
        {isActive && onEndMentorship && (
          <div className="relative">
            <button
              onClick={() => setShowMenu(!showMenu)}
              className="inline-flex items-center justify-center rounded-md p-2 text-slate-600 hover:bg-slate-100 transition-colors"
              aria-label="More options"
            >
              <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 5v.01M12 12v.01M12 19v.01M12 6a1 1 0 110-2 1 1 0 010 2zm0 7a1 1 0 110-2 1 1 0 010 2zm0 7a1 1 0 110-2 1 1 0 010 2z" />
              </svg>
            </button>

            {showMenu && (
              <>
                {/* Backdrop */}
                <div
                  className="fixed inset-0 z-10"
                  onClick={() => setShowMenu(false)}
                />

                {/* Menu */}
                <div className="absolute right-0 top-full mt-2 w-48 bg-white rounded-lg shadow-lg border border-slate-200 py-1 z-20">
                  {isVideoSessionScheduled && (
                    <button
                      onClick={() => {
                        setIsCancelDialogOpen(true);
                        setCancelReason('');
                        setShowMenu(false);
                      }}
                      className="w-full text-left px-4 py-2 text-sm text-orange-700 hover:bg-orange-50 transition-colors"
                    >
                      Cancel Session
                    </button>
                  )}
                  <button
                    onClick={() => {
                      setIsEndDialogOpen(true);
                      setAlsoDisconnect(false);
                      setShowMenu(false);
                    }}
                    className="w-full text-left px-4 py-2 text-sm text-rose-700 hover:bg-rose-50 transition-colors"
                  >
                    End Mentorship
                  </button>
                </div>
              </>
            )}
          </div>
        )}
      </div>

      {/* Session History Expandable Section */}
      {showHistory && (
        <div className="mt-4 pt-4 border-t border-slate-100">
          <h4 className="text-sm font-semibold text-slate-700 mb-3">Session History</h4>
          {historyLoading ? (
            <div className="flex items-center gap-2 text-sm text-slate-500">
              <div className="w-4 h-4 border-2 border-slate-300 border-t-blue-600 rounded-full animate-spin" />
              Loading sessions...
            </div>
          ) : historyList.length === 0 ? (
            <p className="text-sm text-slate-500">No completed sessions yet.</p>
          ) : (
            <div className="space-y-2">
              {historyList.map((sess) => (
                <div
                  key={sess.id}
                  className="flex items-start justify-between bg-slate-50 rounded-lg p-3 text-sm"
                >
                  <div className="flex-1 min-w-0">
                    <div className="font-medium text-slate-800">
                      {formatSessionTime(sess.scheduled_start_time)}
                    </div>
                    <div className="text-slate-500 mt-0.5">
                      Status: <span className="capitalize">{sess.session_status}</span>
                      {sess.duration_minutes && ` · ${sess.duration_minutes} min`}
                    </div>
                    <div className="flex items-center gap-3 mt-1 text-xs text-slate-500">
                      {sess.mentor_rating && (
                        <span className="text-amber-600">Mentor rated: {sess.mentor_rating}/5</span>
                      )}
                      {sess.mentee_rating && (
                        <span className="text-amber-600">Mentee rated: {sess.mentee_rating}/5</span>
                      )}
                      {!sess.mentor_rating && !sess.mentee_rating && (
                        <span className="text-slate-500">No feedback yet</span>
                      )}
                    </div>
                  </div>
                  {sess.meeting_url && (
                    <a
                      href={sess.meeting_url}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="ml-2 text-blue-600 hover:text-blue-700 text-xs font-medium shrink-0"
                    >
                      Link
                    </a>
                  )}
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {/* Schedule Video Session Modal */}
      <ScheduleVideoSessionModal
        isOpen={showScheduleModal}
        onClose={() => setShowScheduleModal(false)}
        onSuccess={handleScheduleSuccess}
        mentorshipRequestId={requestId || relationshipId}
        mentorName={isMentee ? otherUser?.full_name : null}
        menteeName={!isMentee ? otherUser?.full_name : null}
        videoMeetingLink={videoMeetingLink}
        initialDate={scheduledStartTime ? new Date(scheduledStartTime).toISOString().split('T')[0] : null}
        initialStartTime={scheduledStartTime ? new Date(scheduledStartTime).toTimeString().slice(0, 5) : null}
        initialEndTime={scheduledEndTime ? new Date(scheduledEndTime).toTimeString().slice(0, 5) : null}
      />

      {/* End Mentorship Confirmation Dialog */}
      {isEndDialogOpen && (
        <>
          {/* Backdrop */}
          <div
            className="fixed inset-0 bg-black/50 z-40"
            onClick={() => {
              if (!isEnding) {
                setIsEndDialogOpen(false);
                setAlsoDisconnect(false);
                setEndReason('');
              }
            }}
          />

          {/* Dialog */}
          <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
            <div
              className="bg-white rounded-xl shadow-xl max-w-md w-full p-6 space-y-4"
              onKeyDown={(e) => {
                if (e.key === 'Escape' && !isEnding) {
                  setIsEndDialogOpen(false);
                  setAlsoDisconnect(false);
                  setEndReason('');
                }
              }}
            >
              <h3 className="text-lg font-semibold text-slate-900">
                End this mentorship?
              </h3>

              <p className="text-sm text-slate-600">
                This will move {otherUser?.full_name || 'this person'} to your past mentorships.
                You can still message each other.
              </p>

              {/* Mandatory reason field */}
              <div className="space-y-1">
                <label htmlFor="end-reason" className="block text-sm font-medium text-slate-700">
                  Reason for ending <span className="text-rose-600">*</span>
                </label>
                <textarea
                  id="end-reason"
                  rows={3}
                  value={endReason}
                  onChange={(e) => setEndReason(e.target.value)}
                  disabled={isEnding}
                  placeholder="e.g., goals achieved, scheduling conflict, change of focus..."
                  className="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-rose-500 focus:border-rose-500 text-sm disabled:opacity-60"
                />
                {endReason.trim().length > 0 && endReason.trim().length < 10 && (
                  <p className="text-xs text-amber-600">Please write at least a few words.</p>
                )}
              </div>

              <label className="flex items-start gap-3 p-3 rounded-lg border border-slate-200 hover:bg-slate-50 cursor-pointer">
                <input
                  type="checkbox"
                  checked={alsoDisconnect}
                  onChange={(e) => setAlsoDisconnect(e.target.checked)}
                  disabled={isEnding}
                  className="mt-0.5 text-rose-600 focus:ring-rose-500 rounded"
                />
                <div className="flex-1">
                  <div className="text-sm font-medium text-slate-900">
                    Also remove from my connections
                  </div>
                  <div className="text-xs text-slate-500 mt-0.5">
                    This will remove them from your network entirely.
                  </div>
                </div>
              </label>

              <div className="flex gap-3 pt-2">
                <button
                  onClick={() => {
                    setIsEndDialogOpen(false);
                    setAlsoDisconnect(false);
                    setEndReason('');
                  }}
                  disabled={isEnding}
                  className="flex-1 inline-flex items-center justify-center rounded-lg px-4 py-2 text-sm font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
                >
                  Cancel
                </button>
                <button
                  onClick={handleEndMentorship}
                  disabled={isEnding}
                  autoFocus
                  className="flex-1 inline-flex items-center justify-center rounded-lg px-4 py-2 text-sm font-semibold text-white bg-rose-600 hover:bg-rose-700 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
                >
                  {isEnding ? 'Ending...' : 'End Mentorship'}
                </button>
              </div>
            </div>
          </div>
        </>
      )}

      {/* Cancel Session Confirmation Dialog */}
      {isCancelDialogOpen && (
        <>
          {/* Backdrop */}
          <div
            className="fixed inset-0 bg-black/50 z-40"
            onClick={() => {
              if (!isCancelling) {
                setIsCancelDialogOpen(false);
                setCancelReason('');
              }
            }}
          />

          {/* Dialog */}
          <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
            <div
              className="bg-white rounded-xl shadow-xl max-w-md w-full p-6 space-y-4"
              onKeyDown={(e) => {
                if (e.key === 'Escape' && !isCancelling) {
                  setIsCancelDialogOpen(false);
                  setCancelReason('');
                }
              }}
            >
              <h3 className="text-lg font-semibold text-slate-900">
                Cancel Scheduled Session
              </h3>
              <p className="text-sm text-slate-600">
                This will cancel the scheduled video session. The other party will be notified.
              </p>

              {/* Mandatory reason field */}
              <div className="space-y-1">
                <label htmlFor="cancel-reason" className="block text-sm font-medium text-slate-700">
                  Cancellation reason <span className="text-rose-600">*</span>
                </label>
                <textarea
                  id="cancel-reason"
                  rows={3}
                  value={cancelReason}
                  onChange={(e) => setCancelReason(e.target.value)}
                  disabled={isCancelling}
                  placeholder="e.g., scheduling conflict, illness, change of plans..."
                  className="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-orange-500 focus:border-orange-500 text-sm disabled:opacity-60"
                />
                {cancelReason.trim().length > 0 && cancelReason.trim().length < 10 && (
                  <p className="text-xs text-amber-600">Please write at least 10 characters.</p>
                )}
              </div>

              <div className="flex gap-3 pt-2">
                <button
                  onClick={() => {
                    setIsCancelDialogOpen(false);
                    setCancelReason('');
                  }}
                  disabled={isCancelling}
                  className="flex-1 inline-flex items-center justify-center rounded-lg px-4 py-2 text-sm font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
                >
                  Keep Session
                </button>
                <button
                  onClick={handleCancelSession}
                  disabled={isCancelling || !cancelReason.trim() || cancelReason.trim().length < 10}
                  autoFocus
                  className="flex-1 inline-flex items-center justify-center rounded-lg px-4 py-2 text-sm font-semibold text-white bg-orange-600 hover:bg-orange-700 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
                >
                  {isCancelling ? 'Cancelling...' : 'Cancel Session'}
                </button>
              </div>
            </div>
          </div>
        </>
      )}

      {/* Session Details Dialog */}
      <SessionDetails
        open={sessionDetailsOpen}
        onClose={handleCloseSessionDetails}
        mentorshipRequest={{
          id: requestId,
          mentor_id: isMentee ? otherUser?.id : null,
          mentee_id: !isMentee ? otherUser?.id : null,
          mentor: isMentee ? otherUser : null,
          mentee: !isMentee ? otherUser : null,
          scheduled_start_time: scheduledStartTime,
          scheduled_end_time: scheduledEndTime,
          meeting_url: videoMeetingLink,
          duration_minutes: 30,
        }}
        sessionHistory={sessionHistory}
      />
    </div>
  );
}

// GAP 6 FIX: MentorshipProgress component
function MentorshipProgress({ relationshipId, role }) {
  const [progress, setProgress] = useState(null);
  const [loading, setLoading] = useState(false);
  const [newGoalText, setNewGoalText] = useState('');
  const [showAddGoal, setShowAddGoal] = useState(false);
  const [showFeedbackModal, setShowFeedbackModal] = useState(false);
  const [feedbackText, setFeedbackText] = useState('');
  const feedbackModalRef = useRef(null);

  useEffect(() => {
    if (showFeedbackModal && feedbackModalRef.current) {
      const cleanup = trapFocus(feedbackModalRef.current);
      return cleanup;
    }
  }, [showFeedbackModal]);

  useEffect(() => {
    fetchProgress();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [relationshipId]);

  const fetchProgress = async () => {
    try {
      const { data, error } = await supabase.rpc('get_mentorship_progress', {
        p_relationship_id: relationshipId
      });
      if (error) throw error;
      if (data?.success) {
        setProgress(data.progress);
      }
    } catch (err) {
      logger.error('Failed to fetch mentorship progress', err);
    }
  };

  const toggleGoal = async (goalId) => {
    setLoading(true);
    try {
      const { data, error } = await supabase.rpc('toggle_goal_achieved', {
        p_relationship_id: relationshipId,
        p_goal_id: goalId
      });
      if (error) throw error;
      if (data?.success) {
        await fetchProgress();
        toast.success(data.achieved ? 'Goal achieved! 🎉' : 'Goal marked incomplete');
      }
    } catch (err) {
      toast.error('Failed to update goal: ' + err.message);
    } finally {
      setLoading(false);
    }
  };

  const addGoal = async () => {
    if (!newGoalText.trim()) return;

    setLoading(true);
    try {
      const currentGoals = progress?.goals || [];
      const newGoal = {
        id: Date.now().toString(),
        text: newGoalText.trim(),
        achieved: false
      };

      const { data, error } = await supabase.rpc('update_mentorship_goals', {
        p_relationship_id: relationshipId,
        p_goals: [...currentGoals, newGoal]
      });

      if (error) throw error;
      if (data?.success) {
        await fetchProgress();
        setNewGoalText('');
        setShowAddGoal(false);
        toast.success('Goal added!');
      }
    } catch (err) {
      toast.error('Failed to add goal: ' + err.message);
    } finally {
      setLoading(false);
    }
  };

  const submitFeedback = async () => {
    if (!feedbackText.trim()) return;

    setLoading(true);
    try {
      const { data, error } = await supabase.rpc('submit_mentorship_feedback', {
        p_relationship_id: relationshipId,
        p_feedback: feedbackText.trim()
      });

      if (error) throw error;
      if (data?.success) {
        await fetchProgress();
        setShowFeedbackModal(false);
        setFeedbackText('');
        toast.success(data.auto_completed ? 'Feedback submitted! Relationship auto-completed.' : 'Feedback submitted!');
      }
    } catch (err) {
      toast.error('Failed to submit feedback: ' + err.message);
    } finally {
      setLoading(false);
    }
  };

  if (!progress) return null;

  const goals = progress.goals || [];
  const achievedCount = goals.filter(g => g.achieved).length;
  const isMentor = role === 'mentor';

  return (
    <div className="mt-3 pt-3 border-t border-slate-200">
      {/* Progress Bar */}
      <div className="mb-3">
        <div className="flex items-center justify-between text-xs mb-1">
          <span className="font-medium text-slate-700">
            Progress: {achievedCount}/{goals.length} goals
          </span>
          <span className="text-slate-500">{progress.progress_percentage}%</span>
        </div>
        <div className="w-full bg-slate-200 rounded-full h-2">
          <div
            className="bg-green-500 h-2 rounded-full transition-all duration-300"
            style={{ width: `${progress.progress_percentage}%` }}
          />
        </div>
      </div>

      {/* Goals List */}
      {goals.length > 0 && (
        <div className="space-y-1.5 mb-3">
          {goals.map((goal, idx) => (
            <div key={goal.id || idx} className="flex items-center gap-2">
              <button
                onClick={() => !loading && toggleGoal(goal.id || idx.toString())}
                disabled={loading}
                className={clsx(
                  'flex-shrink-0 w-5 h-5 rounded border flex items-center justify-center transition-colors',
                  goal.achieved
                    ? 'bg-green-500 border-green-500 text-white'
                    : 'border-slate-300 hover:border-green-400'
                )}
              >
                {goal.achieved && <CheckCircleIcon className="w-4 h-4" />}
              </button>
              <span className={clsx(
                'text-sm',
                goal.achieved ? 'text-slate-500 line-through' : 'text-slate-700'
              )}>
                {goal.text}
              </span>
            </div>
          ))}
        </div>
      )}

      {/* Add Goal */}
      {showAddGoal ? (
        <div className="flex gap-2 mb-3">
          <input
            type="text"
            value={newGoalText}
            onChange={(e) => setNewGoalText(e.target.value)}
            onKeyPress={(e) => e.key === 'Enter' && addGoal()}
            placeholder="Enter new goal..."
            className="flex-1 text-sm border border-slate-300 rounded px-2 py-1 focus:ring-1 focus:ring-blue-500"
            disabled={loading}
          />
          <button
            onClick={addGoal}
            disabled={loading || !newGoalText.trim()}
            className="text-sm bg-blue-600 text-white px-3 py-1 rounded hover:bg-blue-700 disabled:opacity-50"
          >
            Add
          </button>
          <button
            onClick={() => { setShowAddGoal(false); setNewGoalText(''); }}
            className="text-sm text-slate-600 px-2"
          >
            Cancel
          </button>
        </div>
      ) : (
        <button
          onClick={() => setShowAddGoal(true)}
          disabled={loading}
          className="text-sm text-blue-600 hover:text-blue-700 flex items-center gap-1 mb-3"
        >
          <PlusIcon className="w-4 h-4" />
          Add Goal
        </button>
      )}

      {/* Feedback Section */}
      {progress.can_submit_feedback && (
        <div className="border-t border-slate-200 pt-3">
          <div className="flex items-center justify-between">
            <span className="text-sm text-slate-600">
              {isMentor ?
                (progress.mentor_feedback_submitted ? 'Your feedback submitted ✓' : 'Share your feedback as mentor') :
                (progress.mentee_feedback_submitted ? 'Your feedback submitted ✓' : 'Share your feedback as mentee')
              }
            </span>
            {!isMentor && !progress.mentee_feedback_submitted && (
              <button
                onClick={() => setShowFeedbackModal(true)}
                disabled={loading}
                className="text-sm bg-purple-100 text-purple-700 px-3 py-1 rounded hover:bg-purple-200"
              >
                Leave Feedback
              </button>
            )}
            {isMentor && !progress.mentor_feedback_submitted && (
              <button
                onClick={() => setShowFeedbackModal(true)}
                disabled={loading}
                className="text-sm bg-purple-100 text-purple-700 px-3 py-1 rounded hover:bg-purple-200"
              >
                Leave Feedback
              </button>
            )}
          </div>
          {achievedCount === goals.length && goals.length > 0 && (
            <p className="text-xs text-green-600 mt-1">
              🎉 All goals achieved! Leave feedback to complete the mentorship.
            </p>
          )}
        </div>
      )}

      {/* Feedback Modal — replaces window.prompt() for accessibility */}
      {showFeedbackModal && (
        <div
          ref={feedbackModalRef}
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 backdrop-blur-sm px-4"
          role="dialog"
          aria-modal="true"
          aria-labelledby="feedback-modal-title"
        >
          <div className="bg-white rounded-xl shadow-xl max-w-md w-full p-6">
            <h3 id="feedback-modal-title" className="text-lg font-semibold text-gray-900">
              Leave Feedback
            </h3>
            <p className="text-sm text-gray-600 mt-2">
              Share your thoughts on this mentorship experience.
            </p>
            <textarea
              value={feedbackText}
              onChange={(e) => setFeedbackText(e.target.value)}
              placeholder="What went well? What could improve?"
              rows={4}
              className="w-full mt-4 border border-gray-300 rounded-lg px-3 py-2 text-sm focus:ring-2 focus:ring-purple-400 focus:border-purple-400"
            />
            <div className="flex justify-end gap-2 mt-4">
              <button
                onClick={() => { setShowFeedbackModal(false); setFeedbackText(''); }}
                disabled={loading}
                className="px-4 py-2 rounded-lg text-sm font-medium text-gray-700 hover:bg-gray-100 disabled:opacity-50"
              >
                Cancel
              </button>
              <button
                onClick={submitFeedback}
                disabled={loading || !feedbackText.trim()}
                className="px-4 py-2 rounded-lg text-sm font-medium text-white bg-purple-600 hover:bg-purple-700 disabled:opacity-50"
              >
                {loading ? 'Submitting...' : 'Submit Feedback'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

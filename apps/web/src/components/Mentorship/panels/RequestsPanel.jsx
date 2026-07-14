import React, { useEffect, useRef, useState, useCallback } from 'react';
import { useQuery } from '@tanstack/react-query';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { useAuth } from '../../../contexts/AuthContext';
import { useFeatureFlag } from '../../../hooks/useFeatureFlag';
import { useMentorshipRoleContext } from '../../../hooks/useMentorshipRoleContext';
import { fetchMenteeRequests, fetchMentorRequests } from '../../../lib/queries/mentorship';
import { getPublicIdentity } from '../../../lib/hydrateIdentity';
import { respondToMentorshipRequest, cancelMentorshipRequest, notifyMentorshipRequestResponded } from '../../../api/mentorshipApi';
import { mapMentorshipError } from '../../../utils/mentorshipErrorMap';
import { useOpenMentorshipChat } from '../../../hooks/useOpenMentorshipChat';
import MentorshipRequestCard from '../cards/MentorshipRequestCard';
import { toast } from 'react-hot-toast';
import { MENTORSHIP_COPY } from '../../../constants/mentorshipCopy';
import { RequestCardSkeleton } from '../MentorshipSkeleton';

/**
 * Panel showing mentorship requests (sent and received).
 *
 * Prototype alignment:
 * - Dual-role users see a two-column layout (Received | Sent) side by side.
 * - Single-role users see a toggle between Sent / Received.
 * - Each column has a count badge and a "needs response" / "waiting" label.
 */
export default function RequestsPanel({ sub, highlightRequestId }) {
  const { user } = useAuth();
  const mentorshipEnabled = useFeatureFlag('mentorship_enabled');
  const roleContext = useMentorshipRoleContext();
  const [searchParams, setSearchParams] = useSearchParams();
  const navigate = useNavigate();
  const [activeSub, setActiveSub] = useState(sub === 'received' ? 'received' : 'sent');
  const isSent = activeSub === 'sent';
  const highlightRef = useRef(null);
  const { openChat } = useOpenMentorshipChat();

  const { isMenteeApproved, hasMentorProfile, mentorStatus } = roleContext;
  const isApprovedMentor = hasMentorProfile && mentorStatus === 'approved';
  const isDualRole = isMenteeApproved && isApprovedMentor;

  const handleSubChange = useCallback((nextSub) => {
    setActiveSub(nextSub);
    const params = new URLSearchParams(searchParams);
    params.set('tab', 'requests');
    params.set('sub', nextSub);
    setSearchParams(params);
  }, [searchParams, setSearchParams]);

  // Fetch sent requests (mentee side)
  const {
    data: sentRequests,
    isLoading: sentLoading,
    error: sentError,
    refetch: refetchSent,
  } = useQuery({
    queryKey: ['mentorship-requests', user?.id, 'sent'],
    queryFn: async () => {
      if (!user?.id || !isMenteeApproved) return [];
      const query = await fetchMenteeRequests(user.id, { status: 'pending' });
      const { data, error } = query;
      if (error) throw error;
      const rows = data || [];
      return Promise.all(
        rows.map(async (req) => {
          const out = { ...req };
          if (req.mentor_id) {
            out.mentor = await getPublicIdentity(req.mentor_id);
          }
          return out;
        }),
      );
    },
    enabled: !!user?.id && isMenteeApproved,
    staleTime: 30 * 1000,
  });

  // Fetch received requests (mentor side)
  const {
    data: receivedRequests,
    isLoading: receivedLoading,
    error: receivedError,
    refetch: refetchReceived,
  } = useQuery({
    queryKey: ['mentorship-requests', user?.id, 'received'],
    queryFn: async () => {
      if (!user?.id || !isApprovedMentor) return [];
      const query = await fetchMentorRequests(user.id, { status: 'pending' });
      const { data, error } = query;
      if (error) throw error;
      const rows = data || [];
      return Promise.all(
        rows.map(async (req) => {
          const out = { ...req };
          if (req.mentee_id) {
            out.mentee = await getPublicIdentity(req.mentee_id);
          }
          return out;
        }),
      );
    },
    enabled: !!user?.id && isApprovedMentor,
    staleTime: 30 * 1000,
  });

  // Scroll to highlighted request
  useEffect(() => {
    if (highlightRequestId && highlightRef.current) {
      setTimeout(() => {
        highlightRef.current?.scrollIntoView({ behavior: 'smooth', block: 'center' });
      }, 300);
    }
  }, [highlightRequestId]);

  const handleAccept = async (request) => {
    try {
      const { relationshipId } = await respondToMentorshipRequest(request.id, 'accepted');
      toast.success('Mentorship request accepted');
      if (request.mentee_id) {
        const mentorName = request.mentor?.full_name || request.mentor?.name || 'Your mentor';
        notifyMentorshipRequestResponded(request.mentee_id, 'accepted', mentorName).catch(() => {});
      }
      refetchReceived();
      if (relationshipId) {
        openChat(relationshipId);
      }
    } catch (error) {
      const mapped = mapMentorshipError(error);
      toast.error(mapped.message);
    }
  };

  const handleReject = async (requestId, reason) => {
    try {
      await respondToMentorshipRequest(requestId, 'rejected', reason);
      toast.success('Request declined');
      const request = receivedRequests?.find((r) => r.id === requestId);
      if (request?.mentee_id) {
        const mentorName = request.mentor?.full_name || request.mentor?.name || 'Your mentor';
        notifyMentorshipRequestResponded(request.mentee_id, 'rejected', mentorName, reason).catch(() => {});
      }
      refetchReceived();
    } catch (error) {
      const mapped = mapMentorshipError(error);
      toast.error(mapped.message);
    }
  };

  const handleCancel = async (requestId) => {
    try {
      await cancelMentorshipRequest(requestId);
      toast.success('Request cancelled');
      refetchSent();
    } catch (error) {
      const mapped = mapMentorshipError(error);
      toast.error(mapped.message);
    }
  };

  if (!mentorshipEnabled) return null;

  // Render a single request list (used for both single-column and two-column modes)
  const renderRequestList = (direction, requests, isLoading, error, refetch) => {
    if (error) {
      return (
        <div className="bg-white rounded-lg border border-slate-200 p-6">
          <p className="text-rose-600 mb-3">Error loading requests: {error.message}</p>
          <button
            type="button"
            onClick={() => refetch()}
            className="inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-blue-400 focus:ring-offset-2"
          >
            Retry
          </button>
        </div>
      );
    }

    if (isLoading) {
      return (
        <div role="status" aria-live="polite">
          <span className="sr-only">Loading requests...</span>
          <RequestCardSkeleton count={3} />
        </div>
      );
    }

    if (!requests || requests.length === 0) {
      return (
        <div className="bg-white rounded-lg border border-slate-200 p-8 text-center">
          <div className="text-3xl mb-3">
            {direction === 'sent' ? '📨' : '📬'}
          </div>
          <h4 className="text-sm font-semibold text-slate-900 mb-1">
            {direction === 'sent'
              ? MENTORSHIP_COPY.emptyStates.requests.sent.none.title
              : MENTORSHIP_COPY.emptyStates.requests.received.none.title}
          </h4>
          <p className="text-sm text-slate-500">
            {direction === 'sent'
              ? MENTORSHIP_COPY.emptyStates.requests.sent.none.body
              : MENTORSHIP_COPY.emptyStates.requests.received.none.body}
          </p>
        </div>
      );
    }

    return (
      <div className="space-y-3 page-enter">
        {requests.map((request) => (
          <div
            key={request.id}
            ref={request.id === highlightRequestId ? highlightRef : null}
          >
            <MentorshipRequestCard
              direction={direction}
              otherUser={direction === 'sent' ? request.mentor : request.mentee}
              status={request.status}
              requestId={request.id}
              createdAt={request.created_at}
              relationshipId={request.relationship_id}
              onAccept={direction === 'received' ? () => handleAccept(request) : undefined}
              onReject={direction === 'received' ? (reason) => handleReject(request.id, reason) : undefined}
              onCancel={direction === 'sent' ? () => handleCancel(request.id) : undefined}
              highlighted={request.id === highlightRequestId}
              message={request.message}
              goals={request.goals}
            />
          </div>
        ))}
      </div>
    );
  };

  // Render a column header with count badge — prototype panel-title pattern
  const renderColumnHeader = (title, count, subtitle) => (
    <div className="flex items-center justify-between mb-3 pb-3 border-b border-slate-100">
      <div className="flex items-center gap-2">
        <h3 className="text-base font-semibold text-slate-900">{title}</h3>
        {count > 0 && (
          <span className="inline-flex items-center justify-center min-w-[20px] h-5 px-1.5 rounded-full bg-ocean-50 text-ocean-700 text-xs font-bold">
            {count}
          </span>
        )}
      </div>
      <span className="text-xs text-slate-500">{subtitle}</span>
    </div>
  );

  // Two-column layout for dual-role users
  if (isDualRole) {
    return (
      <div className="space-y-6">
      {/* Header — prototype eyebrow + section copy pattern */}
      <div className="flex flex-col sm:flex-row sm:items-start sm:justify-between gap-3">
        <div>
          <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1.5">Requests</p>
          <h2 className="text-xl font-bold text-slate-900">Manage mentorship requests</h2>
          <p className="text-sm text-slate-600 mt-1 max-w-2xl">
            Review the context behind every request before accepting or declining.
          </p>
        </div>
        <button
          onClick={() => navigate('/mentorship?tab=discover')}
          className="inline-flex items-center rounded-md bg-ocean-600 px-4 py-2 text-sm font-semibold text-white hover:bg-ocean-700 transition-colors whitespace-nowrap"
        >
          Find a mentor
        </button>
      </div>

        <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
          {/* Received column — prototype panel pattern */}
          <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-5">
            {renderColumnHeader(
              'Received',
              receivedRequests?.length || 0,
              'Needs your response',
            )}
            {renderRequestList('received', receivedRequests, receivedLoading, receivedError, refetchReceived)}
          </div>

          {/* Sent column — prototype panel pattern */}
          <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-5">
            {renderColumnHeader(
              'Sent',
              sentRequests?.length || 0,
              'Waiting for response',
            )}
            {renderRequestList('sent', sentRequests, sentLoading, sentError, refetchSent)}
          </div>
        </div>
      </div>
    );
  }

  // Single-column layout with toggle for non-dual-role users
  const showReceivedToggle = isApprovedMentor;
  const showSentToggle = isMenteeApproved;

  return (
    <div className="space-y-6">
      {/* Header — prototype eyebrow + section copy pattern */}
      <div>
        <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1.5">Requests</p>
        <h2 className="text-xl font-bold text-slate-900">
          {isSent ? 'Requests I Sent' : 'Requests I Received'}
        </h2>
        <p className="text-sm text-slate-600 mt-1 max-w-2xl">
          {isSent
            ? MENTORSHIP_COPY.emptyStates.requests.sent.none.body
            : MENTORSHIP_COPY.emptyStates.requests.received.none.body}
        </p>

        {/* Toggle between Sent / Received if user has both capabilities */}
        {showReceivedToggle && showSentToggle && (
          <div className="mt-4 inline-flex rounded-full bg-slate-100 p-1 text-sm">
            <button
              type="button"
              className={`px-3 py-1.5 rounded-full ${isSent ? 'bg-white shadow text-slate-900' : 'text-slate-600 hover:text-slate-900'}`}
              onClick={() => handleSubChange('sent')}
            >
              Sent
            </button>
            <button
              type="button"
              className={`px-3 py-1.5 rounded-full ${!isSent ? 'bg-white shadow text-slate-900' : 'text-slate-600 hover:text-slate-900'}`}
              onClick={() => handleSubChange('received')}
            >
              Received
            </button>
          </div>
        )}
      </div>

      {/* Request list */}
      {isSent
        ? renderRequestList('sent', sentRequests, sentLoading, sentError, refetchSent)
        : renderRequestList('received', receivedRequests, receivedLoading, receivedError, refetchReceived)}
    </div>
  );
}

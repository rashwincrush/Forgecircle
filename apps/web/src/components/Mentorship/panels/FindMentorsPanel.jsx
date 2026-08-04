import React, { useState, useMemo } from 'react';
import { useNavigate } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { getMentorsForCurrentMentee } from '../../../api/mentorship';
import { useAuth } from '../../../contexts/AuthContext';
import { useFeatureFlag } from '../../../hooks/useFeatureFlag';
import { useOpenMentorshipChat } from '../../../hooks/useOpenMentorshipChat';
import { useMentorshipSummary } from '../../../hooks/useMentorshipSummary';
import { cancelMentorshipRequest } from '../../../api/mentorshipApi';
import { mapMentorshipError } from '../../../utils/mentorshipErrorMap';
import { getMentorCapacityState } from '../../../utils/mentorshipStatus';
import MentorCapacityPill from '../MentorCapacityPill';
import { toast } from 'react-hot-toast';
import { MentorCardSkeleton } from '../MentorshipSkeleton';
import { EmptyState } from '../../shared/ListStates';
import FeatureUnavailable from '../../shared/FeatureUnavailable';

/**
 * Panel for browsing and requesting mentors.
 * Integrated with useOpenMentorshipChat for accepted relationships.
 */
export default function FindMentorsPanel() {
  const { user } = useAuth();
  const mentorshipEnabled = useFeatureFlag('mentorship_enabled');
  // VULN-027: Gate alumni-to-student mentorship with alumni_student_mentorship_enabled
  const alumniStudentMentorshipEnabled = useFeatureFlag('alumni_student_mentorship_enabled');
  const navigate = useNavigate();
  const { openChat, loadingId } = useOpenMentorshipChat();
  const [searchQuery, setSearchQuery] = useState('');
  const [showAcceptingOnly, setShowAcceptingOnly] = useState(true);
  const [topicFilter, setTopicFilter] = useState('');
  const [availabilityFilter, setAvailabilityFilter] = useState('');
  const [cancellingRequestId, setCancellingRequestId] = useState(null);
  const { requests, relationships, pendingRequestCount, hasReachedRequestLimit, refetch: refetchSummary } = useMentorshipSummary();

  // Max pending requests constant (matches backend)
  const MAX_PENDING_REQUESTS = 5;
  const {
    data: mentors = [],
    isLoading,
    error,
    refetch,
  } = useQuery({
    queryKey: ['find-mentors', user?.id, showAcceptingOnly],
    queryFn: async () => {
      const data = await getMentorsForCurrentMentee({ limit: 50, offset: 0 });

      let filtered = data || [];

      // Filter for availability + capacity (server-derived flags)
      if (showAcceptingOnly) {
        filtered = filtered.filter((m) => {
          const current = m.current_mentees_count || 0;
          const max = m.max_mentees || 0;
          return m.is_available_for_mentorship && (max <= 0 || current < max);
        });
      }

      return filtered;
    },
    enabled: !!user?.id,
    staleTime: 0,
    refetchOnMount: 'always',
    refetchOnWindowFocus: false,
  });

  // Extract unique expertise topics from all mentors for the filter dropdown
  const availableTopics = useMemo(() => {
    const topicSet = new Set();
    (mentors || []).forEach((m) => {
      if (Array.isArray(m.expertise)) {
        m.expertise.forEach((t) => {
          if (t && typeof t === 'string') topicSet.add(t.trim());
        });
      }
    });
    return Array.from(topicSet).sort();
  }, [mentors]);

  // Client-side text search + topic + availability filtering over the fetched mentor list
  const filteredMentors = useMemo(() => {
    let result = mentors || [];

    // Text search
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      result = result.filter((m) => (
        (m.full_name || '').toLowerCase().includes(q) ||
        (m.organization || '').toLowerCase().includes(q) ||
        (m.title || '').toLowerCase().includes(q) ||
        (Array.isArray(m.expertise) && m.expertise.some((t) => t.toLowerCase().includes(q)))
      ));
    }

    // Topic/expertise filter
    if (topicFilter) {
      result = result.filter((m) =>
        Array.isArray(m.expertise) && m.expertise.some((t) => t === topicFilter)
      );
    }

    // Availability filter
    if (availabilityFilter) {
      result = result.filter((m) => {
        const current = m.current_mentees_count || 0;
        const max = m.max_mentees || 0;
        const hasCapacity = m.is_available_for_mentorship && (max <= 0 || current < max);
        if (availabilityFilter === 'high') {
          // High capacity: more than 50% slots open
          if (max <= 0) return m.is_available_for_mentorship;
          const openSlots = max - current;
          return m.is_available_for_mentorship && openSlots >= Math.ceil(max * 0.5);
        }
        if (availabilityFilter === 'medium') {
          // Some capacity: at least 1 slot open
          return hasCapacity;
        }
        if (availabilityFilter === 'full') {
          // At or near capacity
          return !hasCapacity;
        }
        return true;
      });
    }

    return result;
  }, [mentors, searchQuery, topicFilter, availabilityFilter]);

  // Get relationship state for a mentor
  const getRelationshipState = (mentorUserId) => {
    if (!user?.id) return { state: 'none', activeRel: null };

    const rels = relationships.filter(
      (r) => r.mentor_id === mentorUserId && r.mentee_id === user.id
    );
    const activeRel = rels.find((r) => r.status === 'active');
    if (activeRel) return { state: 'request_accepted', activeRel };

    const reqs = requests.filter(
      (r) => r.mentor_id === mentorUserId && r.mentee_id === user.id
    );

    const pendingReq = reqs.find((r) => r.status === 'pending');
    if (pendingReq) return { state: 'request_pending', activeRel: null, pendingRequest: pendingReq };

    return { state: 'none', activeRel: null, pendingRequest: null };
  };

  const handleRequestMentorship = (mentorRouteId) => {
    if (!mentorRouteId) return;
    // Route through the mentor profile page so the user can write a
    // personalized message and goals in the existing modal.
    navigate(`/mentorship/mentor/${mentorRouteId}?openRequest=1`);
  };

  const handleCancelRequest = async (requestId) => {
    if (!requestId) return;

    setCancellingRequestId(requestId);
    try {
      await cancelMentorshipRequest(requestId);
      toast.success('Mentorship request cancelled');
      // Refetch summary to update request state
      if (refetchSummary) refetchSummary();
    } catch (error) {
      const mapped = mapMentorshipError(error);
      toast.error(mapped.message || 'Failed to cancel request');
    } finally {
      setCancellingRequestId(null);
    }
  };

  const handleOpenChat = (relationshipId) => {
    if (relationshipId) {
      openChat(relationshipId);
    }
  };

  if (!mentorshipEnabled) return null;

  // VULN-027: Alumni-to-student mentorship sub-feature gate
  if (!alumniStudentMentorshipEnabled) {
    return (
      <FeatureUnavailable
        title="Alumni Mentorship Unavailable"
        message="The alumni-to-student mentorship feature is not enabled for your tenant."
      />
    );
  }

  return (
    <div className="space-y-6">
      {/* Header — prototype eyebrow + section copy pattern */}
      <div className="flex flex-col sm:flex-row sm:items-start sm:justify-between gap-3">
        <div>
          <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1.5">Discover</p>
          <h2 className="text-xl font-bold text-slate-900">Find the right mentor</h2>
          <p className="text-sm text-slate-600 mt-1 max-w-2xl">
            Search by the outcome you want, then send a focused request with your context.
          </p>
        </div>
        <button
          onClick={() => navigate('/mentorship?tab=profile&mode=mentee')}
          className="inline-flex items-center rounded-md border border-slate-300 bg-white px-4 py-2 text-sm font-semibold text-slate-700 hover:bg-slate-50 transition-colors whitespace-nowrap"
        >
          Update mentee profile
        </button>
      </div>

      {/* Request Counter - Progressive indicator */}
      <div className="bg-white rounded-lg border border-slate-200 p-4">
        <div className="space-y-2">
          {/* Progress Bar */}
          <div className="h-1 w-full bg-slate-100 rounded-full overflow-hidden">
            <div
              className={`h-full rounded-full transition-all duration-300 ${
                pendingRequestCount <= 3
                  ? 'bg-slate-400'
                  : pendingRequestCount === 4
                    ? 'bg-slate-400'
                    : 'bg-red-500'
              }`}
              style={{ width: `${(pendingRequestCount / MAX_PENDING_REQUESTS) * 100}%` }}
              aria-hidden="true"
            />
          </div>

          {/* Counter Text */}
          <div className="flex items-center justify-between text-sm">
            <span
              className={`${
                pendingRequestCount <= 3
                  ? 'text-slate-500'
                  : pendingRequestCount === 4
                    ? 'text-slate-600 font-medium'
                    : 'text-red-600 font-semibold'
              }`}
              aria-live="polite"
              aria-label={`${pendingRequestCount} of ${MAX_PENDING_REQUESTS} mentor requests used`}
            >
              {pendingRequestCount <= 3 && (
                <>{pendingRequestCount} of {MAX_PENDING_REQUESTS} mentor requests used</>
              )}
              {pendingRequestCount === 4 && (
                <>4 of 5 requests used — 1 remaining</>
              )}
              {pendingRequestCount >= 5 && (
                <>You've reached your 5 request limit</>
              )}
            </span>

            {pendingRequestCount >= 5 && (
              <button
                onClick={() => navigate('/mentorship?tab=requests&sub=sent')}
                className="text-sm font-medium text-red-600 hover:text-red-700 underline"
              >
                View pending requests →
              </button>
            )}
          </div>

          {/* Helper text for 5/5 state */}
          {pendingRequestCount >= 5 && (
            <p className="text-xs text-red-500">
              Cancel a pending request to send a new one.
            </p>
          )}
        </div>
      </div>

      {/* Filter Bar — prototype discover-toolbar pattern */}
      <div className="flex flex-col sm:flex-row gap-2.5">
        <div className="flex-1 relative">
          <span className="absolute left-3 top-1/2 -translate-y-1/2 text-slate-400 text-lg pointer-events-none">⌕</span>
          <input
            type="search"
            placeholder="Search expertise, role, or industry..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full pl-9 pr-3 py-2 border border-slate-300 rounded-md bg-white text-sm text-slate-700 focus:ring-2 focus:ring-ocean-400 focus:border-transparent"
            aria-label="Search mentors"
          />
        </div>
        <select
          value={topicFilter}
          onChange={(e) => setTopicFilter(e.target.value)}
          className="px-4 py-2 border border-slate-300 rounded-md bg-white text-sm text-slate-700 focus:ring-2 focus:ring-slate-400 focus:border-transparent"
          aria-label="Filter by topic"
        >
          <option value="">All topics</option>
          {availableTopics.map((topic) => (
            <option key={topic} value={topic}>{topic}</option>
          ))}
        </select>
        <select
          value={availabilityFilter}
          onChange={(e) => setAvailabilityFilter(e.target.value)}
          className="px-4 py-2 border border-slate-300 rounded-md bg-white text-sm text-slate-700 focus:ring-2 focus:ring-slate-400 focus:border-transparent"
          aria-label="Filter by availability"
        >
          <option value="">Any availability</option>
          <option value="high">High capacity</option>
          <option value="medium">Some capacity</option>
          <option value="full">At capacity</option>
        </select>
        <label className="flex items-center gap-2 px-4 py-2 bg-white border border-slate-300 rounded-md cursor-pointer hover:bg-slate-50 whitespace-nowrap">
          <input
            type="checkbox"
            checked={showAcceptingOnly}
            onChange={(e) => setShowAcceptingOnly(e.target.checked)}
            className="w-4 h-4 text-slate-900 border-slate-300 rounded focus:ring-slate-400"
          />
          <span className="text-sm text-slate-700">Accepting only</span>
        </label>
      </div>

      {/* Active filter indicator */}
      {(topicFilter || availabilityFilter || searchQuery) && (
        <div className="flex items-center gap-2 text-sm">
          <span className="text-slate-500">
            Showing {filteredMentors.length} of {mentors.length} mentors
          </span>
          {(topicFilter || availabilityFilter || searchQuery) && (
            <button
              onClick={() => {
                setTopicFilter('');
                setAvailabilityFilter('');
                setSearchQuery('');
              }}
              className="text-ocean-600 hover:text-ocean-700 font-medium"
            >
              Clear filters
            </button>
          )}
        </div>
      )}

      {/* Loading State */}
      {isLoading && (
        <div role="status" aria-live="polite">
          <span className="sr-only">Loading mentors...</span>
          <MentorCardSkeleton count={4} />
        </div>
      )}

      {/* Error State */}
      {error && !isLoading && (
        <div className="bg-white rounded-lg border border-slate-200 p-6">
          <p className="text-rose-600 mb-3">
            We couldn’t load mentors. Please try again.
          </p>
          <button
            type="button"
            onClick={() => refetch()}
            className="inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-blue-400 focus:ring-offset-2"
          >
            Retry
          </button>
        </div>
      )}

      {/* Empty State */}
      {!isLoading && !error && mentors.length === 0 && (
        <EmptyState iconType="users" title="No mentors found" description="Try adjusting your search criteria to find available mentors." />
      )}

      {/* Mentor Cards — prototype 3-column grid with compact cards */}
      {!isLoading && !error && mentors.length > 0 && filteredMentors.length > 0 && (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4 page-enter">
          {filteredMentors.map((mentor, index) => {
            const currentCount = mentor.current_mentees_count || 0;
            const maxCount = mentor.max_mentees || 0;
            const capacityState = getMentorCapacityState(
              mentor.is_available_for_mentorship,
              currentCount,
              maxCount
            );

            const { state: relationshipState, activeRel, pendingRequest } = getRelationshipState(mentor.user_id);
            const isAccepted = relationshipState === 'request_accepted';
            const isPending = relationshipState === 'request_pending';

            return (
              <div
                key={mentor.id}
                className="bg-white rounded-lg border border-slate-200 shadow-sm p-4 hover:shadow-md transition-shadow flex flex-col"
              >
                {/* Mentor head — avatar + name/role (prototype pattern) */}
                <div className="flex items-center gap-3 mb-3">
                  <img
                    src={mentor.avatar_url || '/default-avatar.svg'}
                    alt={mentor.full_name || 'Mentor avatar'}
                    className="w-10 h-10 rounded-full object-cover flex-shrink-0"
                  />
                  <div className="flex-1 min-w-0">
                    <h3 className="text-sm font-bold text-slate-900 truncate">
                      {mentor.full_name}
                    </h3>
                    <p className="text-xs text-slate-500 truncate">
                      {mentor.title || 'Professional'}{mentor.organization ? ` at ${mentor.organization}` : ''}
                    </p>
                  </div>
                </div>

                {/* Mentoring statement (brief) */}
                {mentor.mentoring_statement && (
                  <p className="text-xs text-slate-600 line-clamp-2 mb-3">
                    {mentor.mentoring_statement}
                  </p>
                )}

                {/* Expertise tags (prototype tag-row pattern) */}
                {Array.isArray(mentor.expertise) && mentor.expertise.length > 0 && (
                  <div className="flex flex-wrap gap-1.5 mb-3">
                    {mentor.expertise.slice(0, 3).map((tag, i) => (
                      <span
                        key={i}
                        className="inline-flex items-center rounded-full bg-slate-100 px-2 py-0.5 text-[11px] font-medium text-slate-600"
                      >
                        {tag}
                      </span>
                    ))}
                    {mentor.expertise.length > 3 && (
                      <span className="inline-flex items-center text-[11px] text-slate-400">
                        +{mentor.expertise.length - 3}
                      </span>
                    )}
                  </div>
                )}

                {/* Capacity (prototype capacity text pattern) */}
                <div className="mb-3">
                  <MentorCapacityPill
                    isAvailable={mentor.is_available_for_mentorship}
                    current={currentCount}
                    max={maxCount}
                  />
                </div>

                {/* Actions — push to bottom with flex */}
                <div className="flex gap-2 mt-auto">
                  {isAccepted ? (
                    <button
                      onClick={() => handleOpenChat(activeRel?.id)}
                      disabled={!!activeRel?.id && loadingId === activeRel.id}
                      className="flex-1 inline-flex items-center justify-center rounded-md px-3 py-2 text-sm font-semibold text-white bg-ocean-600 hover:bg-ocean-700 disabled:opacity-60 transition-colors"
                    >
                      {activeRel?.id && loadingId === activeRel.id ? 'Opening…' : 'Open Chat'}
                    </button>
                  ) : isPending ? (
                    <button
                      onClick={() => handleCancelRequest(pendingRequest?.id)}
                      disabled={cancellingRequestId === pendingRequest?.id}
                      className="flex-1 inline-flex items-center justify-center rounded-md px-3 py-2 text-sm font-semibold text-rose-600 bg-rose-50 hover:bg-rose-100 border border-rose-200 transition-colors disabled:opacity-60"
                    >
                      {cancellingRequestId === pendingRequest?.id ? 'Cancelling…' : 'Cancel Request'}
                    </button>
                  ) : (
                    <button
                      onClick={() => handleRequestMentorship(mentor.user_id || mentor.id)}
                      disabled={
                        capacityState === 'at_capacity' ||
                        hasReachedRequestLimit
                      }
                      title={
                        hasReachedRequestLimit
                          ? `You have ${pendingRequestCount} pending requests (max ${MAX_PENDING_REQUESTS})`
                          : capacityState === 'at_capacity'
                            ? 'This mentor is at capacity'
                            : 'Request mentorship'
                      }
                      className="flex-1 inline-flex items-center justify-center rounded-md px-3 py-2 text-sm font-semibold text-white bg-ocean-600 hover:bg-ocean-700 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
                    >
                      {hasReachedRequestLimit ? 'Limit Reached' : 'View & Request'}
                    </button>
                  )}
                  <button
                    onClick={() => navigate(`/mentorship/mentor/${mentor.id}`)}
                    className="inline-flex items-center justify-center rounded-md px-3 py-2 text-sm font-medium text-slate-700 bg-white border border-slate-300 hover:bg-slate-50 transition-colors"
                  >
                    Profile
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}

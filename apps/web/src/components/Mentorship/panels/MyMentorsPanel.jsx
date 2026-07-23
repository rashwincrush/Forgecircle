import React, { useEffect, useRef } from 'react';
import { useNavigate } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { useAuth } from '../../../contexts/AuthContext';
import { useFeatureFlag } from '../../../hooks/useFeatureFlag';
import { supabase } from '../../../utils/supabase';
import MentorshipRelationshipCard from '../cards/MentorshipRelationshipCard';
import { getPublicIdentity } from '../../../lib/hydrateIdentity';
import { RelationshipCardSkeleton } from '../MentorshipSkeleton';
import { EmptyState } from '../../shared/ListStates';

/**
 * Panel showing active and past mentorships where user is mentee.
 */
export default function MyMentorsPanel({ highlightRelationshipId }) {
  const { user } = useAuth();
  const mentorshipEnabled = useFeatureFlag('mentorship_enabled');
  const highlightRef = useRef(null);
  const navigate = useNavigate();

  // Fetch relationships where user is mentee
  const { data: relationships, isLoading, error, refetch } = useQuery({
    queryKey: ['my-mentors', user?.id],
    queryFn: async () => {
      if (!user?.id) return [];

      // P2-SEC: Select only needed columns
      const { data, error } = await supabase
        .from('v_my_mentorship_relationships')
        .select('id, mentor_id, mentee_id, mentor_name, mentor_avatar, status, start_date, end_date')
        .eq('mentee_id', user.id)
        .order('start_date', { ascending: false });

      if (error) throw error;

      const rows = data || [];

      // Hydrate mentor identities via getPublicIdentity to ensure names/avatars
      // always come from the canonical profile/directory.
      return Promise.all(
        rows.map(async (rel) => ({
          ...rel,
          mentor: await getPublicIdentity(rel.mentor_id),
        })),
      );
    },
    enabled: !!user?.id,
    staleTime: 30 * 1000,
  });

  // Deduplicate by mentor so each mentor appears at most once.
  // If there are multiple relationships with the same mentor, keep the one
  // with the latest start_date (and let status drive Active vs Past).
  const dedupedRelationships = React.useMemo(() => {
    if (!relationships || !Array.isArray(relationships)) return [];

    const byMentor = new Map();
    for (const rel of relationships) {
      const existing = byMentor.get(rel.mentor_id);
      if (!existing) {
        byMentor.set(rel.mentor_id, rel);
        continue;
      }

      const existingStart = existing.start_date ? new Date(existing.start_date).getTime() : 0;
      const currentStart = rel.start_date ? new Date(rel.start_date).getTime() : 0;
      if (currentStart > existingStart) {
        byMentor.set(rel.mentor_id, rel);
      }
    }

    return Array.from(byMentor.values());
  }, [relationships]);

  // Scroll to highlighted relationship
  useEffect(() => {
    if (highlightRelationshipId && highlightRef.current) {
      setTimeout(() => {
        highlightRef.current?.scrollIntoView({ behavior: 'smooth', block: 'center' });
      }, 300);
    }
  }, [highlightRelationshipId]);

  const handleEndMentorship = () => {
    // Card handles RPC + toasts; panel only needs to refresh the list.
    refetch();
  };

  // Separate active and past
  const activeRelationships = dedupedRelationships.filter(r => r.status === 'active');
  const pastRelationships = dedupedRelationships.filter(r => r.status !== 'active');

  if (error) {
    return (
      <div className="bg-white rounded-lg border border-slate-200 p-6">
        <p className="text-rose-600 mb-3">Error loading mentors: {error.message}</p>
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

  if (!mentorshipEnabled) return null;

  return (
    <div className="space-y-8">
      {/* Header — prototype eyebrow + section copy pattern */}
      <div>
        <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1.5">My mentorships</p>
        <h2 className="text-xl font-bold text-slate-900">My Mentors</h2>
        <p className="text-sm text-slate-600 mt-1 max-w-2xl">
          Keep goals, notes, and communication in one shared space.
        </p>
      </div>

      {/* Loading State */}
      {isLoading && (
        <div role="status" aria-live="polite">
          <span className="sr-only">Loading mentors...</span>
          <RelationshipCardSkeleton count={3} />
        </div>
      )}

      {/* Empty State */}
      {!isLoading && (!relationships || relationships.length === 0) && (
        <EmptyState
          iconType="users"
          title="No mentors yet"
          description="Browse available mentors and send a mentorship request to get started."
          actionLabel="Find mentors"
          onAction={() => navigate('/mentorship?tab=discover')}
        />
      )}

      {/* Active Mentorships */}
      {!isLoading && activeRelationships.length > 0 && (
        <div className="space-y-4 page-enter">
          <h3 className="text-lg font-semibold text-slate-900">Active</h3>
          {activeRelationships.map((rel) => (
            <div
              key={rel.id}
              ref={rel.id === highlightRelationshipId ? highlightRef : null}
            >
              <MentorshipRelationshipCard
                role="mentee"
                otherUser={rel.mentor || { id: rel.mentor_id, full_name: 'Unknown User' }}
                status={rel.status}
                relationshipId={rel.id}
                requestId={rel.mentorship_request_id}
                startedAt={rel.start_date}
                hasMessages={rel.has_messages}
                onEndMentorship={handleEndMentorship}
                onScheduleSuccess={refetch}
                highlighted={rel.id === highlightRelationshipId}
                videoMeetingLink={rel.video_meeting_link}
                scheduledStartTime={rel.scheduled_start_time}
                scheduledEndTime={rel.scheduled_end_time}
                isVideoSessionScheduled={rel.is_video_session_scheduled}
              />
            </div>
          ))}
        </div>
      )}

      {/* Past Mentorships */}
      {!isLoading && pastRelationships.length > 0 && (
        <div className="space-y-4">
          <h3 className="text-lg font-semibold text-slate-900">Past</h3>
          {pastRelationships.map((rel) => (
            <div
              key={rel.id}
              ref={rel.id === highlightRelationshipId ? highlightRef : null}
            >
              <MentorshipRelationshipCard
                role="mentee"
                otherUser={rel.mentor || { id: rel.mentor_id, full_name: 'Unknown User' }}
                status={rel.status}
                relationshipId={rel.id}
                requestId={rel.mentorship_request_id}
                startedAt={rel.start_date}
                endedAt={rel.end_date}
                hasMessages={rel.has_messages}
                highlighted={rel.id === highlightRelationshipId}
                videoMeetingLink={rel.video_meeting_link}
                scheduledStartTime={rel.scheduled_start_time}
                scheduledEndTime={rel.scheduled_end_time}
                isVideoSessionScheduled={rel.is_video_session_scheduled}
              />
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

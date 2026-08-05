import React, { useCallback, useMemo } from 'react';
import { useNavigate } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '../../../utils/supabase';
import { useMentorshipRoleContext } from '../../../hooks/useMentorshipRoleContext';
import { useAuth } from '../../../contexts/AuthContext.js';
import { usePermissions } from '../../../hooks/usePermissions';
import { getPublicIdentity } from '../../../lib/hydrateIdentity';
import {
  MagnifyingGlassIcon,
  UserGroupIcon,
  EnvelopeIcon,
  CalendarDaysIcon,
  Cog6ToothIcon,
  ShieldCheckIcon,
  ArrowRightIcon,
} from '@heroicons/react/24/outline';
import MentorMatchCard from '../MentorMatchCard';
import ErrorBoundary from '../../shared/ErrorBoundary';

/**
 * FC-UI-11: Mentorship Home panel.
 * Provides an overview with metrics, upcoming sessions, active relationships,
 * and quick navigation cards based on role/capability.
 *
 * Prototype alignment:
 * - Metrics row: Active relationships, Upcoming sessions, Open requests, Goal progress
 * - Upcoming sessions preview (top 2)
 * - Active relationships preview (top 2)
 * - Quick action cards for navigation
 */
export default function MentorshipHomePanel() {
  const navigate = useNavigate();
  const roleContext = useMentorshipRoleContext();
  const { user, profile } = useAuth();
  const { isAdmin } = usePermissions();

  const {
    isStudent,
    isMenteeApproved,
    hasMentorProfile,
    mentorStatus,
  } = roleContext;

  const isApprovedMentor = hasMentorProfile && mentorStatus === 'approved';
  const isPendingMentor = hasMentorProfile && mentorStatus && mentorStatus !== 'approved';

  const goTo = useCallback((tab, extra) => {
    const params = new URLSearchParams({ tab });
    if (extra) Object.entries(extra).forEach(([k, v]) => params.set(k, v));
    navigate(`/mentorship?${params.toString()}`);
  }, [navigate]);

  // Fetch active relationships for preview + metrics
  const { data: relationships = [] } = useQuery({
    queryKey: ['home-relationships', user?.id],
    queryFn: async () => {
      if (!user?.id) return [];
      const { data, error } = await supabase
        .from('v_my_mentorship_relationships')
        .select('id, status, mentor_id, mentee_id, start_date, end_date, goals, progress_percentage')
        .or(`mentor_id.eq.${user.id},mentee_id.eq.${user.id}`)
        .eq('status', 'active')
        .order('start_date', { ascending: false })
        .limit(6);
      if (error) throw error;
      const rows = data || [];
      return Promise.all(
        rows.map(async (rel) => {
          const isMentor = rel.mentor_id === user.id;
          const otherId = isMentor ? rel.mentee_id : rel.mentor_id;
          const other = await getPublicIdentity(otherId);
          return { ...rel, isMentor, other };
        }),
      );
    },
    enabled: !!user?.id,
    staleTime: 30 * 1000,
  });

  // Fetch upcoming sessions for preview + metrics
  const { data: upcomingSessions = [] } = useQuery({
    queryKey: ['home-sessions', user?.id],
    queryFn: async () => {
      if (!user?.id) return [];
      const { data, error } = await supabase
        .from('mentorship_requests')
        .select('id, mentor_id, mentee_id, scheduled_start_time, scheduled_end_time, is_video_session_scheduled, video_meeting_link, message, goals')
        .eq('status', 'accepted')
        .eq('is_video_session_scheduled', true)
        .gte('scheduled_start_time', new Date().toISOString())
        .or(`mentor_id.eq.${user.id},mentee_id.eq.${user.id}`)
        .order('scheduled_start_time', { ascending: true })
        .limit(5);
      if (error) throw error;
      const rows = data || [];
      return Promise.all(
        rows.map(async (s) => {
          const isMentor = s.mentor_id === user.id;
          const otherId = isMentor ? s.mentee_id : s.mentor_id;
          const other = await getPublicIdentity(otherId);
          return { ...s, isMentor, other };
        }),
      );
    },
    enabled: !!user?.id,
    staleTime: 30 * 1000,
  });

  // Fetch pending request counts
  const { data: requestCounts } = useQuery({
    queryKey: ['home-request-counts', user?.id],
    queryFn: async () => {
      if (!user?.id) return { sent: 0, received: 0 };
      const [sent, received] = await Promise.all([
        supabase
          .from('mentorship_requests')
          .select('id', { count: 'exact', head: true })
          .eq('mentee_id', user.id)
          .eq('status', 'pending'),
        supabase
          .from('mentorship_requests')
          .select('id', { count: 'exact', head: true })
          .eq('mentor_id', user.id)
          .eq('status', 'pending'),
      ]);
      return { sent: sent.count || 0, received: received.count || 0 };
    },
    enabled: !!user?.id,
    staleTime: 30 * 1000,
  });

  // Calculate metrics
  const metrics = useMemo(() => {
    const activeAsMentee = relationships.filter((r) => !r.isMentor).length;
    const activeAsMentor = relationships.filter((r) => r.isMentor).length;
    const totalActive = relationships.length;
    const upcomingCount = upcomingSessions.length;
    const openRequests = (requestCounts?.sent || 0) + (requestCounts?.received || 0);

    // Goal progress: average progress_percentage across active relationships
    const relsWithProgress = relationships.filter((r) => r.progress_percentage != null);
    const avgProgress =
      relsWithProgress.length > 0
        ? Math.round(relsWithProgress.reduce((sum, r) => sum + (r.progress_percentage || 0), 0) / relsWithProgress.length)
        : 0;

    return {
      totalActive,
      activeAsMentee,
      activeAsMentor,
      upcomingCount,
      openRequests,
      sentRequests: requestCounts?.sent || 0,
      receivedRequests: requestCounts?.received || 0,
      avgProgress,
    };
  }, [relationships, upcomingSessions, requestCounts]);

  // Build quick-action cards based on role/capability
  const cards = useMemo(() => {
    const list = [];

    // Discover mentors
    if (isMenteeApproved || isStudent || !hasMentorProfile) {
      list.push({
        key: 'discover',
        title: 'Discover Mentors',
        description: 'Browse approved mentors and send mentorship requests.',
        icon: MagnifyingGlassIcon,
        accent: 'bg-ocean-50 text-ocean-700 border-ocean-100',
        onClick: () => goTo('discover'),
      });
    }

    // My Mentorship (mentee view)
    if (isMenteeApproved) {
      list.push({
        key: 'my-mentors',
        title: 'My Mentors',
        description: `Active mentorships: ${metrics.activeAsMentee}`,
        icon: UserGroupIcon,
        accent: 'bg-emerald-50 text-emerald-700 border-emerald-100',
        onClick: () => goTo('my-mentorship', { mySub: 'mentors' }),
      });
    }

    // My Mentorship (mentor view)
    if (isApprovedMentor) {
      list.push({
        key: 'my-mentees',
        title: 'My Mentees',
        description: `Active mentees: ${metrics.activeAsMentor}`,
        icon: UserGroupIcon,
        accent: 'bg-indigo-50 text-indigo-700 border-indigo-100',
        onClick: () => goTo('my-mentorship', { mySub: 'mentees' }),
      });
    }

    // Requests
    if (isMenteeApproved || isApprovedMentor || isPendingMentor) {
      const pendingCount = metrics.sentRequests + metrics.receivedRequests;
      list.push({
        key: 'requests',
        title: 'Requests',
        description:
          pendingCount > 0
            ? `${pendingCount} pending request${pendingCount > 1 ? 's' : ''}`
            : 'No pending requests',
        icon: EnvelopeIcon,
        accent: 'bg-slate-50 text-slate-700 border-slate-100',
        onClick: () => goTo('requests'),
      });
    }

    // Sessions
    list.push({
      key: 'sessions',
      title: 'Sessions',
      description: 'View upcoming and past mentorship sessions.',
      icon: CalendarDaysIcon,
      accent: 'bg-purple-50 text-purple-700 border-purple-100',
      onClick: () => goTo('sessions'),
    });

    // Mentorship Profile
    list.push({
      key: 'profile',
      title: isStudent ? 'Mentee Profile' : 'Mentorship Profile',
      description: isStudent
        ? 'Update your learning goals and preferences.'
        : 'Manage your mentee goals and mentor offering.',
      icon: Cog6ToothIcon,
      accent: 'bg-slate-50 text-slate-700 border-slate-200',
      onClick: () => goTo('profile'),
    });

    // Admin
    if (isAdmin) {
      list.push({
        key: 'admin',
        title: 'Mentorship Administration',
        description: 'Review and approve mentor applications.',
        icon: ShieldCheckIcon,
        accent: 'bg-rose-50 text-rose-700 border-rose-100',
        onClick: () => goTo('admin'),
      });
    }

    return list;
  }, [
    isStudent,
    isMenteeApproved,
    hasMentorProfile,
    isApprovedMentor,
    isPendingMentor,
    isAdmin,
    metrics,
    goTo,
  ]);

  // Format date for session preview
  const formatSessionDate = (isoStr) => {
    if (!isoStr) return null;
    const d = new Date(isoStr);
    return {
      day: d.getDate(),
      month: d.toLocaleString('en-US', { month: 'short' }).toUpperCase(),
      time: d.toLocaleString('en-US', { hour: 'numeric', minute: '2-digit' }),
    };
  };

  // Time-based greeting
  const greeting = useMemo(() => {
    const hour = new Date().getHours();
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }, []);

  const userFirstName = useMemo(() => {
    const name = user?.user_metadata?.full_name || profile?.full_name || '';
    return name ? name.split(' ')[0] : '';
  }, [user, profile]);

  return (
    <div className="space-y-6">
      {/* Pending mentor status banner */}
      {isPendingMentor && (
        <div
          className={`rounded-lg border p-4 ${
            mentorStatus === 'pending'
              ? 'bg-slate-50 border-slate-200 text-slate-800'
              : 'bg-rose-50 border-rose-200 text-rose-800'
          }`}
        >
          <p className="text-sm font-medium">
            {mentorStatus === 'pending'
              ? 'Your mentor application is pending admin approval.'
              : 'Your mentor application was not approved.'}
          </p>
          <button
            onClick={() => goTo('profile', { mode: 'mentor' })}
            className="mt-2 text-sm font-semibold underline hover:no-underline"
          >
            {mentorStatus === 'pending' ? 'Edit mentor profile' : 'Resubmit application'}
          </button>
        </div>
      )}

      {/* Section heading with eyebrow + status pill (prototype pattern) */}
      <div className="flex items-start justify-between gap-3">
        <div>
          <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1.5">
            {greeting}{userFirstName ? `, ${userFirstName}` : ''}
          </p>
          <h2 className="text-xl font-bold text-slate-900">Keep your momentum</h2>
        </div>
        {isApprovedMentor && isMenteeApproved && (
          <span className="inline-flex items-center rounded-full bg-emerald-50 px-2.5 py-1 text-xs font-bold text-emerald-700 whitespace-nowrap">
            Profiles approved
          </span>
        )}
      </div>

      {/* Home grid: welcome panel + upcoming sessions (prototype 2-col pattern) */}
      <div className="grid grid-cols-1 lg:grid-cols-[1.1fr_0.9fr] gap-4">
        {/* Welcome / next-best-action panel with accent border (prototype feature-panel) */}
        <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-5 border-t-4 border-t-ocean-500">
          <p className="text-[11px] font-extrabold uppercase tracking-[0.08em] text-ocean-600 mb-2">
            Your next best action
          </p>
          {upcomingSessions.length > 0 ? (
            <>
              <h3 className="text-lg font-bold text-slate-900 mb-2">
                Prepare for your next session
              </h3>
              <p className="text-sm text-slate-600 leading-relaxed max-w-prose">
                {upcomingSessions[0]?.other?.full_name || 'Your mentor'} is waiting for your updated progress. Add it to your plan before your next check-in.
              </p>
              <button
                onClick={() => goTo('sessions')}
                className="mt-4 inline-flex items-center rounded-md bg-ocean-600 px-4 py-2 text-sm font-semibold text-white hover:bg-ocean-700 transition-colors"
              >
                Open session plan
              </button>
              {metrics.avgProgress > 0 && (
                <div className="mt-5">
                  <div className="flex items-center justify-between text-xs text-slate-500 mb-2">
                    <span>Plan progress</span>
                    <strong className="text-slate-700 font-semibold">
                      {metrics.avgProgress}% complete
                    </strong>
                  </div>
                  <div className="h-2 w-full bg-slate-100 rounded-full overflow-hidden">
                    <div
                      className="h-full bg-teal-500 rounded-full transition-all duration-300"
                      style={{ width: `${metrics.avgProgress}%` }}
                      aria-hidden="true"
                    />
                  </div>
                </div>
              )}
            </>
          ) : (
            <>
              <h3 className="text-lg font-bold text-slate-900 mb-2">
                {isMenteeApproved || isStudent ? 'Find your first mentor' : 'Set up your mentor profile'}
              </h3>
              <p className="text-sm text-slate-600 leading-relaxed max-w-prose">
                {isMenteeApproved || isStudent
                  ? 'Browse approved alumni mentors and send a focused request with your goals.'
                  : 'Tell members what you can help with, how you prefer to work, and your available capacity.'}
              </p>
              <button
                onClick={() => goTo(isMenteeApproved || isStudent ? 'discover' : 'profile', isMenteeApproved || isStudent ? {} : { mode: 'mentor' })}
                className="mt-4 inline-flex items-center gap-1.5 rounded-md bg-ocean-600 px-4 py-2 text-sm font-semibold text-white hover:bg-ocean-700 transition-colors"
              >
                {isMenteeApproved || isStudent ? (
                  <><MagnifyingGlassIcon className="w-4 h-4" /> Find a mentor</>
                ) : (
                  'Become a mentor'
                )}
              </button>
            </>
          )}
        </div>

        {/* Upcoming sessions preview panel (prototype event-item pattern) */}
        <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-5">
          <div className="flex items-center justify-between mb-3">
            <h3 className="text-base font-semibold text-slate-900">Upcoming</h3>
            <button
              onClick={() => goTo('sessions')}
              className="text-sm font-semibold text-ocean-600 hover:text-ocean-700"
            >
              View all
            </button>
          </div>
          {upcomingSessions.length === 0 ? (
            <div className="py-6 text-center">
              <CalendarDaysIcon className="w-8 h-8 text-slate-300 mx-auto mb-2" />
              <p className="text-sm text-slate-500">No upcoming sessions scheduled.</p>
              <button
                onClick={() => goTo('sessions')}
                className="mt-2 text-sm font-medium text-ocean-600 hover:text-ocean-700"
              >
                Schedule a session →
              </button>
            </div>
          ) : (
            <div>
              {upcomingSessions.slice(0, 3).map((s) => {
                const dateInfo = formatSessionDate(s.scheduled_start_time);
                return (
                  <div
                    key={s.id}
                    className="flex items-center gap-3 py-3 border-b border-slate-100 last:border-0"
                  >
                    {dateInfo && (
                      <div className="flex-shrink-0 w-11 h-12 rounded-md bg-ocean-50 text-ocean-700 flex flex-col items-center justify-center">
                        <strong className="text-base font-bold leading-none">{dateInfo.day}</strong>
                        <span className="text-[9px] font-bold leading-none mt-0.5">{dateInfo.month}</span>
                      </div>
                    )}
                    <div className="flex-1 min-w-0">
                      <p className="text-sm font-semibold text-slate-900 truncate">
                        {s.goals || s.message || 'Mentorship session'}
                      </p>
                      <p className="text-xs text-slate-500 truncate mt-0.5">
                        {s.other?.full_name || 'Unknown'} · {dateInfo?.time}
                      </p>
                    </div>
                    <span
                      className={`flex-shrink-0 w-2 h-2 rounded-full ${
                        s.isMentor ? 'bg-teal-500' : 'bg-ocean-500'
                      }`}
                      title={s.isMentor ? 'You are mentoring' : 'You are mentee'}
                    />
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </div>

      {/* AI Mentor Match — shown for students/mentees looking for a mentor */}
      {(isMenteeApproved || isStudent) && metrics.activeAsMentee === 0 && (
        <ErrorBoundary>
          <MentorMatchCard />
        </ErrorBoundary>
      )}

      {/* Metrics row (prototype 4-col compact cards) */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
        <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-4">
          <span className="block text-xs text-slate-500">Active relationships</span>
          <strong className="block text-2xl font-bold text-slate-900 mt-1.5">
            {metrics.totalActive}
          </strong>
          {metrics.totalActive > 0 && (
            <small className="block text-xs text-slate-500 mt-1">
              {metrics.activeAsMentor > 0 && `${metrics.activeAsMentor} as mentor`}
              {metrics.activeAsMentor > 0 && metrics.activeAsMentee > 0 && ' · '}
              {metrics.activeAsMentee > 0 && `${metrics.activeAsMentee} as mentee`}
            </small>
          )}
        </div>
        <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-4">
          <span className="block text-xs text-slate-500">Upcoming sessions</span>
          <strong className="block text-2xl font-bold text-slate-900 mt-1.5">
            {metrics.upcomingCount}
          </strong>
          {upcomingSessions.length > 0 && upcomingSessions[0]?.scheduled_start_time && (
            <small className="block text-xs text-slate-500 mt-1">
              Next: {new Date(upcomingSessions[0].scheduled_start_time).toLocaleDateString('en-US', { day: 'numeric', month: 'short' })}
            </small>
          )}
        </div>
        <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-4">
          <span className="block text-xs text-slate-500">Open requests</span>
          <strong className="block text-2xl font-bold text-slate-900 mt-1.5">
            {metrics.openRequests}
          </strong>
          {metrics.openRequests > 0 && (
            <small className="block text-xs text-slate-500 mt-1">
              {metrics.sentRequests > 0 && `${metrics.sentRequests} sent`}
              {metrics.sentRequests > 0 && metrics.receivedRequests > 0 && ' · '}
              {metrics.receivedRequests > 0 && `${metrics.receivedRequests} received`}
            </small>
          )}
        </div>
        <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-4">
          <span className="block text-xs text-slate-500">Goal progress</span>
          <strong className="block text-2xl font-bold text-slate-900 mt-1.5">
            {metrics.avgProgress}%
          </strong>
          {metrics.totalActive > 0 && (
            <div className="mt-2 h-1.5 w-full bg-slate-100 rounded-full overflow-hidden">
              <div
                className="h-full bg-teal-500 rounded-full transition-all duration-300"
                style={{ width: `${metrics.avgProgress}%` }}
                aria-hidden="true"
              />
            </div>
          )}
        </div>
      </div>

      {/* Active relationships section heading (prototype pattern) */}
      <div className="flex items-center justify-between pt-2">
        <h2 className="text-lg font-bold text-slate-900">Active relationships</h2>
        <button
          onClick={() => goTo('my-mentorship')}
          className="text-sm font-semibold text-ocean-600 hover:text-ocean-700"
        >
          Manage relationships
        </button>
      </div>

      {/* Relationship cards grid (prototype card pattern with avatar + status pill + tags) */}
      {relationships.length === 0 ? (
        <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-8 text-center">
          <UserGroupIcon className="w-8 h-8 text-slate-300 mx-auto mb-2" />
          <p className="text-sm text-slate-500">No active relationships yet.</p>
          {(isMenteeApproved || isStudent) && (
            <button
              onClick={() => goTo('discover')}
              className="mt-2 text-sm font-medium text-ocean-600 hover:text-ocean-700"
            >
              Find a mentor →
            </button>
          )}
        </div>
      ) : (
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
          {relationships.slice(0, 4).map((rel) => (
            <div
              key={rel.id}
              className="bg-white rounded-lg border border-slate-200 shadow-sm p-4"
            >
              {/* Top row: avatar + status pill */}
              <div className="flex items-center justify-between mb-3">
                <img
                  src={rel.other?.avatar_url || '/default-avatar.svg'}
                  alt={`${rel.other?.full_name || 'Mentorship contact'} avatar`}
                  className="w-10 h-10 rounded-full object-cover"
                />
                <span
                  className={`inline-flex items-center rounded-full px-2.5 py-1 text-xs font-bold ${
                    rel.isMentor
                      ? 'bg-emerald-50 text-emerald-700'
                      : 'bg-ocean-50 text-ocean-700'
                  }`}
                >
                  {rel.isMentor ? 'Mentor' : 'Mentee'}
                </span>
              </div>
              {/* Name + title */}
              <h3 className="text-sm font-bold text-slate-900 truncate">
                {rel.other?.full_name || 'Unknown'}
              </h3>
              <p className="text-xs text-slate-500 truncate mt-0.5">
                {rel.other?.title || rel.other?.headline || (rel.isMentor ? 'Your mentee' : 'Your mentor')}
              </p>
              {/* Tags */}
              {rel.goals && typeof rel.goals === 'string' && (
                <div className="flex flex-wrap gap-1.5 mt-3">
                  {rel.goals.split(',').slice(0, 3).map((tag, i) => (
                    <span
                      key={i}
                      className="inline-flex items-center rounded-full bg-slate-100 px-2 py-0.5 text-[11px] font-medium text-slate-600"
                    >
                      {tag.trim()}
                    </span>
                  ))}
                </div>
              )}
              {/* Footer: next session + open button */}
              <div className="flex items-center justify-between border-t border-slate-100 pt-3 mt-3">
                <span className="text-xs text-slate-500">
                  {rel.progress_percentage != null && rel.progress_percentage > 0
                    ? `${rel.progress_percentage}% progress`
                    : 'In progress'}
                </span>
                <button
                  onClick={() => goTo('sessions')}
                  className="text-xs font-semibold text-ocean-600 hover:text-ocean-700"
                >
                  Open plan →
                </button>
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Quick action cards */}
      <div className="pt-2">
        <h3 className="text-base font-semibold text-slate-900 mb-3">Quick actions</h3>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
          {cards.map((card) => {
            const Icon = card.icon;
            return (
              <button
                key={card.key}
                onClick={card.onClick}
                className="text-left bg-white rounded-lg border border-slate-200 shadow-sm p-4 hover:shadow-md hover:border-slate-300 transition-all duration-150 focus:outline-none focus:ring-2 focus:ring-ocean-400 focus:ring-offset-2"
              >
                <div className={`inline-flex items-center justify-center w-9 h-9 rounded-lg border ${card.accent}`}>
                  <Icon className="w-4.5 h-4.5" />
                </div>
                <h3 className="mt-2.5 text-sm font-semibold text-slate-900">
                  {card.title}
                </h3>
                <p className="mt-1 text-xs text-slate-600">{card.description}</p>
                <div className="mt-2.5 inline-flex items-center gap-1 text-xs font-semibold text-ocean-600">
                  Open
                  <ArrowRightIcon className="w-3.5 h-3.5" />
                </div>
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
}

import React, { useCallback, useMemo } from 'react';
import { useNavigate } from 'react-router-dom';
import { useMentorshipRoleContext } from '../../../hooks/useMentorshipRoleContext.js';
import { useAuth } from '../../../contexts/AuthContext.js';
import {
  MagnifyingGlassIcon,
  UserGroupIcon,
  EnvelopeIcon,
  CalendarDaysIcon,
  Cog6ToothIcon,
  ShieldCheckIcon,
  ArrowRightIcon,
} from '@heroicons/react/24/outline';

/**
 * FC-UI-11: Mentorship Home panel.
 * Provides an overview and quick navigation cards based on role/capability.
 */
export default function MentorshipHomePanel() {
  const navigate = useNavigate();
  const roleContext = useMentorshipRoleContext();
  const { getUserRole } = useAuth();
  const userRole = getUserRole();
  const isAdmin = userRole === 'admin' || userRole === 'super_admin';

  const {
    isStudent,
    isMenteeApproved,
    hasMentorProfile,
    mentorStatus,
    isDualRole,
    menteeActiveCount,
    menteeRequestsSentCount,
    menteeRequestsReceivedCount,
    mentorCurrentMentees,
  } = roleContext;

  const isApprovedMentor = hasMentorProfile && mentorStatus === 'approved';
  const isPendingMentor = hasMentorProfile && mentorStatus && mentorStatus !== 'approved';

  const goTo = useCallback((tab, extra) => {
    const params = new URLSearchParams({ tab });
    if (extra) Object.entries(extra).forEach(([k, v]) => params.set(k, v));
    navigate(`/mentorship?${params.toString()}`);
  }, [navigate]);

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
        description: `Active mentorships: ${menteeActiveCount || 0}`,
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
        description: `Active mentees: ${mentorCurrentMentees || 0}`,
        icon: UserGroupIcon,
        accent: 'bg-indigo-50 text-indigo-700 border-indigo-100',
        onClick: () => goTo('my-mentorship', { mySub: 'mentees' }),
      });
    }

    // Requests
    if (isMenteeApproved || isApprovedMentor || isPendingMentor) {
      const pendingCount =
        (menteeRequestsSentCount || 0) + (menteeRequestsReceivedCount || 0);
      list.push({
        key: 'requests',
        title: 'Requests',
        description:
          pendingCount > 0
            ? `${pendingCount} pending request${pendingCount > 1 ? 's' : ''}`
            : 'No pending requests',
        icon: EnvelopeIcon,
        accent: 'bg-amber-50 text-amber-700 border-amber-100',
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
    menteeActiveCount,
    mentorCurrentMentees,
    menteeRequestsSentCount,
    menteeRequestsReceivedCount,
    goTo,
  ]);

  // Role-specific welcome message
  const welcomeTitle = useMemo(() => {
    if (isDualRole) return 'Mentor & Mentee Dashboard';
    if (isApprovedMentor) return 'Mentor Dashboard';
    if (isStudent) return 'Mentee Dashboard';
    if (isPendingMentor) return 'Mentor Application';
    return 'Mentorship Dashboard';
  }, [isDualRole, isApprovedMentor, isStudent, isPendingMentor]);

  const welcomeSubtitle = useMemo(() => {
    if (isPendingMentor) {
      return mentorStatus === 'pending'
        ? 'Your mentor application is under review.'
        : 'Your mentor application was not approved. You can resubmit from your profile.';
    }
    if (isStudent) {
      return 'Find mentors, track your requests, and manage your mentorship journey.';
    }
    if (isApprovedMentor && !isMenteeApproved) {
      return 'Guide mentees, review requests, and manage your mentorship sessions.';
    }
    if (isDualRole) {
      return 'You participate as both a mentor and a mentee.';
    }
    return 'Connect with mentors, guide mentees, and grow your professional network.';
  }, [isPendingMentor, mentorStatus, isStudent, isApprovedMentor, isMenteeApproved, isDualRole]);

  return (
    <div className="space-y-6">
      {/* Welcome card */}
      <div className="bg-white rounded-xl border border-slate-200 shadow-sm p-6">
        <h2 className="text-xl font-bold text-slate-900">{welcomeTitle}</h2>
        <p className="text-sm text-slate-600 mt-1">{welcomeSubtitle}</p>
      </div>

      {/* Pending mentor status banner */}
      {isPendingMentor && (
        <div
          className={`rounded-lg border p-4 ${
            mentorStatus === 'pending'
              ? 'bg-amber-50 border-amber-200 text-amber-800'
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

      {/* Quick action cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
        {cards.map((card) => {
          const Icon = card.icon;
          return (
            <button
              key={card.key}
              onClick={card.onClick}
              className="text-left bg-white rounded-xl border border-slate-200 shadow-sm p-5 hover:shadow-md hover:border-slate-300 transition-all duration-150 focus:outline-none focus:ring-2 focus:ring-ocean-400 focus:ring-offset-2"
            >
              <div className={`inline-flex items-center justify-center w-10 h-10 rounded-lg border ${card.accent}`}>
                <Icon className="w-5 h-5" />
              </div>
              <h3 className="mt-3 text-base font-semibold text-slate-900">
                {card.title}
              </h3>
              <p className="mt-1 text-sm text-slate-600">{card.description}</p>
              <div className="mt-3 inline-flex items-center gap-1 text-sm font-medium text-ocean-600">
                Open
                <ArrowRightIcon className="w-4 h-4" />
              </div>
            </button>
          );
        })}
      </div>
    </div>
  );
}

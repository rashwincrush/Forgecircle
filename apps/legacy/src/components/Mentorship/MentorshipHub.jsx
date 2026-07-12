import React, { useMemo, useEffect } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useMentorshipRoleContext } from '../../hooks/useMentorshipRoleContext.js';
import { useAuth } from '../../contexts/AuthContext.js';
import { useFeatureFlags } from '../../hooks/usePayments.js';
import { useFeatureFlag } from '../../hooks/useFeatureFlag.js';
import { FeatureUnavailable } from '../common/FeatureUnavailable';

// Panel imports
import FindMentorsPanel from './panels/FindMentorsPanel';
import MyMentorsPanel from './panels/MyMentorsPanel';
import MyMenteesPanel from './panels/MyMenteesPanel';
import RequestsPanel from './panels/RequestsPanel';
import MentorshipSettingsPanel from './panels/MentorshipSettingsPanel';
import SessionsPanel from './panels/SessionsPanel';

/**
 * Central hub for the Mentorship module.
 * Reads tab/sub/mode from URL and renders the appropriate panel.
 * Applies role-aware default tab logic.
 *
 * Tab guard: redirects unauthorized tabs to the user's default allowed tab.
 * This is a UX guard only — backend RLS remains the authoritative boundary.
 *
 * IMPORTANT: Tab guard uses auth.profile (already loaded) instead of
 * useMentorshipRoleContext's async mentorProfile query. The query may be
 * null on first render, causing an incorrect redirect. profile.is_mentor
 * and profile.mentor_status are synchronous and authoritative.
 */
export default function MentorshipHub() {
  const [searchParams, setSearchParams] = useSearchParams();
  const roleContext = useMentorshipRoleContext();
  const auth = useAuth();
  const profile = auth?.profile;

  // Read query params
  const tabParam = searchParams.get('tab');
  const sub = searchParams.get('sub');
  const mode = searchParams.get('mode');
  const highlightRequestId = searchParams.get('highlightRequestId');
  const highlightRelationshipId = searchParams.get('highlightRelationshipId');

  // Defensive fix: if async roleContext shows approved mentor but sync profile
  // fields are stale (e.g., after admin approval without realtime refresh),
  // trigger a profile refresh so the tab guard becomes consistent.
  useEffect(() => {
    const syncIsMentor = !!profile?.is_mentor;
    const syncMentorStatus = profile?.mentor_status || null;
    const asyncHasMentorProfile = roleContext.hasMentorProfile;
    const asyncMentorStatus = roleContext.mentorStatus;

    const asyncSaysApproved = asyncHasMentorProfile && asyncMentorStatus === 'approved';
    const syncSaysApproved = syncIsMentor && syncMentorStatus === 'approved';

    if (asyncSaysApproved && !syncSaysApproved && auth?.refreshProfile && auth?.user?.id) {
      // Stale profile detected — force refresh once
      auth.refreshProfile(auth.user.id);
    }
  }, [profile?.is_mentor, profile?.mentor_status, roleContext.hasMentorProfile, roleContext.mentorStatus, auth]);

  // Determine default tab based on role when tab param is missing.
  // Uses synchronous profile fields for role checks; async summary counts
  // for request/relationship prioritization only.
  const defaultTab = useMemo(() => {
    const {
      menteeActiveCount,
      menteeRequestsSentCount,
      menteeRequestsReceivedCount,
    } = roleContext;

    const syncIsMentor = !!profile?.is_mentor;
    const syncMentorStatus = profile?.mentor_status || null;
    const syncMenteeStatus = profile?.mentee_status || null;
    const syncRole = profile?.role || 'alumni';
    const syncIsStudent = syncRole === 'student';
    const syncApprovalStatus = profile?.approval_status || null;
    const syncIsApproved = syncApprovalStatus === 'approved' || profile?.is_approved === true;

    const syncIsMenteeApproved = syncIsApproved && (
      syncIsStudent ||
      syncMenteeStatus === 'approved' ||
      syncMenteeStatus === 'pending' ||
      !syncIsMentor
    );

    const syncHasMentorProfile = syncIsMentor && (syncMentorStatus === 'approved' || syncMentorStatus === 'pending' || syncMentorStatus === 'rejected');
    const syncIsDualRole = syncIsMenteeApproved && syncHasMentorProfile && syncMentorStatus === 'approved';

    // Dual-role: prioritize requests if any pending
    if (syncIsDualRole) {
      const hasPendingRequests =
        (menteeRequestsSentCount && menteeRequestsSentCount > 0) ||
        (menteeRequestsReceivedCount && menteeRequestsReceivedCount > 0);

      return hasPendingRequests ? 'requests' : 'mentee';
    }

    // Mentor-only (approved): show mentees
    if (syncHasMentorProfile && !syncIsMenteeApproved && syncMentorStatus === 'approved') {
      return 'mentor';
    }

    // Mentee-only: show find if no active mentors, else show mentors
    if (syncIsMenteeApproved && !syncHasMentorProfile) {
      const hasActiveMentors = menteeActiveCount && menteeActiveCount > 0;
      const hasSentRequests = menteeRequestsSentCount && menteeRequestsSentCount > 0;

      return (hasActiveMentors || hasSentRequests) ? 'mentee' : 'find';
    }

    // Pending/rejected mentor applicant: settings only
    if (syncHasMentorProfile && syncMentorStatus && syncMentorStatus !== 'approved') {
      return 'settings';
    }

    // Fallback: find mentors
    return 'find';
  }, [roleContext, profile]);

  // Tab guard: determine which tabs are allowed for this user.
  // Uses auth.profile (synchronous, already loaded) instead of the async
  // mentorProfile query to avoid flash-of-wrong-tab on initial render.
  const allowedTabs = useMemo(() => {
    // eslint-disable-next-line no-unused-vars
    const { isDualRole, hasMentorProfile, isMenteeApproved, mentorStatus } = roleContext;

    // Prefer synchronous profile fields over async query results
    const syncIsMentor = !!profile?.is_mentor;
    const syncMentorStatus = profile?.mentor_status || null;
    const syncMenteeStatus = profile?.mentee_status || null;
    const syncRole = profile?.role || 'alumni';
    const syncIsStudent = syncRole === 'student';
    const syncApprovalStatus = profile?.approval_status || null;
    const syncIsApproved = syncApprovalStatus === 'approved' || profile?.is_approved === true;

    const syncIsMenteeApproved = syncIsApproved && (
      syncIsStudent ||
      syncMenteeStatus === 'approved' ||
      syncMenteeStatus === 'pending' ||
      !syncIsMentor
    );

    const syncHasMentorProfile = syncIsMentor && (syncMentorStatus === 'approved' || syncMentorStatus === 'pending' || syncMentorStatus === 'rejected');

    // Dual role: both mentee-approved AND has mentor profile
    if (syncIsMenteeApproved && syncHasMentorProfile && syncMentorStatus === 'approved') {
      return ['find', 'mentee', 'mentor', 'requests', 'sessions', 'settings'];
    }

    // Mentor-only (approved)
    if (syncHasMentorProfile && !syncIsMenteeApproved && syncMentorStatus === 'approved') {
      return ['mentor', 'requests', 'sessions', 'settings'];
    }

    // Pending/rejected mentor applicant
    if (syncHasMentorProfile && syncMentorStatus && syncMentorStatus !== 'approved') {
      return ['settings', 'sessions'];
    }

    // Mentee-only (student or alumni mentee)
    if (syncIsMenteeApproved && !syncHasMentorProfile) {
      return ['find', 'mentee', 'requests', 'sessions', 'settings'];
    }

    // Fallback: anyone approved for mentorship can browse and use settings
    return ['find', 'sessions', 'settings'];
  }, [roleContext, profile]);

  const activeTab = tabParam || defaultTab;

  // Feature flag gate — hooks must come before any early return
  const { isLoading: flagsLoading } = useFeatureFlags();
  const mentorshipEnabled = useFeatureFlag('mentorship_enabled'); // entitlement-aware

  // Redirect unauthorized tabs to the default allowed tab
  // Also redirect legacy tab names (plans, appointments, programs) to consolidated 'sessions'
  useEffect(() => {
    const LEGACY_TAB_MAP = { plans: 'sessions', appointments: 'sessions', programs: 'sessions' };
    if (tabParam && LEGACY_TAB_MAP[tabParam]) {
      const next = new URLSearchParams(searchParams);
      next.set('tab', 'sessions');
      // Preserve the old tab as sessionsSub for deep-linking
      next.set('sessionsSub', tabParam === 'appointments' ? 'appointments' : tabParam === 'plans' ? 'plans' : 'programs');
      setSearchParams(next, { replace: true });
      return;
    }
    if (tabParam && !allowedTabs.includes(tabParam)) {
      const next = new URLSearchParams(searchParams);
      next.set('tab', defaultTab);
      setSearchParams(next, { replace: true });
    }
  }, [tabParam, allowedTabs, defaultTab, searchParams, setSearchParams]);

  // Render appropriate panel
  const renderPanel = () => {
    // If current tab is not allowed, render the default panel instead
    const effectiveTab = allowedTabs.includes(activeTab) ? activeTab : defaultTab;

    switch (effectiveTab) {
      case 'find':
        return <FindMentorsPanel />;

      case 'mentee':
        return (
          <MyMentorsPanel
            highlightRelationshipId={highlightRelationshipId}
          />
        );

      case 'mentor':
        return (
          <MyMenteesPanel
            highlightRelationshipId={highlightRelationshipId}
          />
        );

      case 'requests':
        return (
          <RequestsPanel
            sub={sub || 'sent'}
            highlightRequestId={highlightRequestId}
          />
        );

      case 'sessions':
        return <SessionsPanel />;

      case 'settings':
        // If mode is explicitly set in URL, use it. Otherwise show the default
        // dual-option panel so users can choose mentor vs mentee settings.
        {
          const effectiveMode = mode || undefined;
          return <MentorshipSettingsPanel mode={effectiveMode} />;
        }

      default:
        return <FindMentorsPanel />;
    }
  };

  // Feature flag guard must be AFTER all hooks
  if (flagsLoading) {
    return (
      <div className="min-h-[50vh] flex items-center justify-center">
        <div className="w-8 h-8 border-2 border-ocean-600 border-t-transparent rounded-full animate-spin" />
      </div>
    );
  }

  if (!mentorshipEnabled) {
    return <FeatureUnavailable title="Mentorship Unavailable" message="Mentorship is not enabled on your current plan. Upgrade to access this feature." />;
  }

  return (
    <div className="mentorship-hub">
      {renderPanel()}
    </div>
  );
}

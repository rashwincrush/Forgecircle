import React, { useMemo, useEffect } from 'react';
import { useSearchParams } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { useMentorshipRoleContext } from '../../hooks/useMentorshipRoleContext';
import { useAuth } from '../../contexts/AuthContext.js';
import { isAdmin, isStudent } from '../../utils/roleIdentity';
import { useFeatureFlags } from '../../hooks/usePayments.js';
import { useFeatureFlag } from '../../hooks/useFeatureFlag.js';
import { FeatureUnavailable } from '../common/FeatureUnavailable';
import ErrorBoundary from '../shared/ErrorBoundary';

// Panel imports
import FindMentorsPanel from './panels/FindMentorsPanel';
import RequestsPanel from './panels/RequestsPanel';
import MentorshipSettingsPanel from './panels/MentorshipSettingsPanel';
import SessionsPanel from './panels/SessionsPanel';
import MentorshipHomePanel from './panels/MentorshipHomePanel';
import MyMentorshipPanel from './panels/MyMentorshipPanel';
import AdminMentorApprovals from './AdminMentorApprovals.js';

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
function MentorshipHubContent() {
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
  // FC-UI-11: Updated for new tab keys (home, discover, my-mentorship, requests, sessions, profile, admin)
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

      return hasPendingRequests ? 'requests' : 'my-mentorship';
    }

    // Mentor-only (approved): show my mentorship (mentees)
    if (syncHasMentorProfile && !syncIsMenteeApproved && syncMentorStatus === 'approved') {
      return 'my-mentorship';
    }

    // Mentee-only: show discover if no active mentors, else show my mentorship
    if (syncIsMenteeApproved && !syncHasMentorProfile) {
      const hasActiveMentors = menteeActiveCount && menteeActiveCount > 0;
      const hasSentRequests = menteeRequestsSentCount && menteeRequestsSentCount > 0;

      return (hasActiveMentors || hasSentRequests) ? 'my-mentorship' : 'discover';
    }

    // Pending/rejected mentor applicant: profile only
    if (syncHasMentorProfile && syncMentorStatus && syncMentorStatus !== 'approved') {
      return 'profile';
    }

    // Fallback: home
    return 'home';
  }, [roleContext, profile]);

  // Tab guard: determine which tabs are allowed for this user.
  // FC-UI-11: Updated for new tab keys
  const allowedTabs = useMemo(() => {
    const syncIsMentor = !!profile?.is_mentor;
    const syncMentorStatus = profile?.mentor_status || null;
    const syncMenteeStatus = profile?.mentee_status || null;
    const syncRole = profile?.role || 'alumni';
    const syncIsStudent = isStudent(syncRole);
    const syncApprovalStatus = profile?.approval_status || null;
    const syncIsApproved = syncApprovalStatus === 'approved' || profile?.is_approved === true;
    const syncIsAdmin = isAdmin(syncRole);

    const syncIsMenteeApproved = syncIsApproved && (
      syncIsStudent ||
      syncMenteeStatus === 'approved' ||
      syncMenteeStatus === 'pending' ||
      !syncIsMentor
    );

    const syncHasMentorProfile = syncIsMentor && (syncMentorStatus === 'approved' || syncMentorStatus === 'pending' || syncMentorStatus === 'rejected');

    // Dual role: both mentee-approved AND has approved mentor profile
    if (syncIsMenteeApproved && syncHasMentorProfile && syncMentorStatus === 'approved') {
      const tabs = ['home', 'discover', 'my-mentorship', 'requests', 'sessions', 'profile'];
      if (syncIsAdmin) tabs.push('admin');
      return tabs;
    }

    // Mentor-only (approved)
    if (syncHasMentorProfile && !syncIsMenteeApproved && syncMentorStatus === 'approved') {
      const tabs = ['home', 'my-mentorship', 'requests', 'sessions', 'profile'];
      if (syncIsAdmin) tabs.push('admin');
      return tabs;
    }

    // Pending/rejected mentor applicant
    if (syncHasMentorProfile && syncMentorStatus && syncMentorStatus !== 'approved') {
      const tabs = ['home', 'sessions', 'profile'];
      if (syncIsAdmin) tabs.push('admin');
      return tabs;
    }

    // Mentee-only (student or alumni mentee)
    if (syncIsMenteeApproved && !syncHasMentorProfile) {
      const tabs = ['home', 'discover', 'my-mentorship', 'requests', 'sessions', 'profile'];
      if (syncIsAdmin) tabs.push('admin');
      return tabs;
    }

    // Fallback: anyone approved for mentorship can see home, discover, sessions, profile
    const fallback = ['home', 'discover', 'sessions', 'profile'];
    if (syncIsAdmin) fallback.push('admin');
    return fallback;
  }, [profile]);

  // The canonical /mentorship entry point is always the overview. Role-specific
  // destinations remain available through explicit ?tab= links.
  const activeTab = tabParam || 'home';

  // Feature flag gate — hooks must come before any early return
  const { isLoading: flagsLoading } = useFeatureFlags();
  const mentorshipEnabled = useFeatureFlag('mentorship_enabled'); // entitlement-aware

  // Redirect unauthorized tabs to the default allowed tab
  // FC-UI-11: Legacy tab name redirects for backward compatibility
  // P2-5: Skip redirect when profile is not yet loaded to prevent incorrect
  // fallback tab assignment on first render.
  useEffect(() => {
    // Don't redirect while profile is loading — tab guard needs sync profile fields
    if (!profile) return;

    // Legacy tab name → new tab name mapping
    const LEGACY_TAB_MAP = {
      plans: 'sessions',
      appointments: 'sessions',
      programs: 'sessions',
      // FC-UI-11: Old tab names → new tab names
      find: 'discover',
      mentee: 'my-mentorship',
      mentor: 'my-mentorship',
      settings: 'profile',
    };
    if (tabParam && LEGACY_TAB_MAP[tabParam]) {
      const next = new URLSearchParams(searchParams);
      const newTab = LEGACY_TAB_MAP[tabParam];
      next.set('tab', newTab);
      // Preserve sessionsSub for legacy session tab names
      if (newTab === 'sessions' && ['appointments', 'plans', 'programs'].includes(tabParam)) {
        next.set('sessionsSub', tabParam === 'appointments' ? 'appointments' : tabParam === 'plans' ? 'plans' : 'programs');
      }
      // Preserve mode for legacy settings → profile
      if (tabParam === 'settings' && searchParams.get('mode')) {
        next.set('mode', searchParams.get('mode'));
      }
      // Preserve sub for legacy mentee/mentor → my-mentorship
      if (tabParam === 'mentee') {
        next.set('mySub', 'mentors');
      } else if (tabParam === 'mentor') {
        next.set('mySub', 'mentees');
      }
      setSearchParams(next, { replace: true });
      return;
    }
    if (tabParam && !allowedTabs.includes(tabParam)) {
      toast('This tab requires a mentor profile. Redirecting to Discover.', { icon: 'ℹ️' });
      const next = new URLSearchParams(searchParams);
      next.set('tab', defaultTab);
      setSearchParams(next, { replace: true });
    }
  }, [tabParam, allowedTabs, defaultTab, searchParams, setSearchParams, profile]);

  // Render appropriate panel
  // FC-UI-11: New tab keys (home, discover, my-mentorship, requests, sessions, profile, admin)
  const renderPanel = () => {
    const effectiveTab = allowedTabs.includes(activeTab) ? activeTab : defaultTab;
    const mySub = searchParams.get('mySub') || 'mentors';

    switch (effectiveTab) {
      case 'home':
        return <MentorshipHomePanel />;

      case 'discover':
        return <FindMentorsPanel />;

      case 'my-mentorship':
        return (
          <MyMentorshipPanel
            sub={mySub}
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

      case 'profile':
        {
          const effectiveMode = mode || undefined;
          return <MentorshipSettingsPanel mode={effectiveMode} />;
        }

      case 'admin':
        return <AdminMentorApprovals />;

      default:
        return <MentorshipHomePanel />;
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

// Wrap with ErrorBoundary to catch role-based logic errors (FC-UI-04)
export default function MentorshipHub(props) {
  return (
    <ErrorBoundary>
      <MentorshipHubContent {...props} />
    </ErrorBoundary>
  );
}

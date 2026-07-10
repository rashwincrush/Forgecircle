import React, { useState, useEffect, useRef, useCallback } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useApproval } from '../../hooks/useApproval';
import { useNotification } from '../../hooks/useNotification'; // Import useAuth
import { Link, useLocation, useNavigate } from 'react-router-dom';
// Removed legacy useRecentActivity in favor of self-contained ActivitiesWidget
import { supabase } from '../../utils/supabase'; // Updated Supabase client import
import toast from 'react-hot-toast'; // For error notifications
import logger from '../../utils/logger';
import { useSLOTracker } from '../../hooks/useSLOTracker';
import MyGroupsWidget from './MyGroupsWidget';
import ActivitiesWidget from './ActivitiesWidget';
import NewsWidget from './NewsWidget';
import AlumniReferralSummarySection from '../Placement/AlumniReferralSummarySection';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import { ErrorBoundary } from '../shared/ErrorBoundary';
import { WelcomeGuide, QuickActions } from './WelcomeGuide';
import ApprovalStatusWidget from './ApprovalStatusWidget';
import AlumniConversionPrompt from './AlumniConversionPrompt';
import DriveDeadlinesWidget from './DriveDeadlinesWidget';
import {
  UsersIcon,
  CalendarIcon,
  BriefcaseIcon,
  AcademicCapIcon,
  ChatBubbleLeftRightIcon,
  DocumentIcon,
  ClipboardDocumentCheckIcon
} from '@heroicons/react/24/outline';


// Minimal loading spinner for initial page load
const PageLoadingSpinner = ({ message = 'Loading dashboard...' }) => (
  <div className="flex items-center justify-center min-h-[300px]" role="status" aria-live="polite">
    <div className="flex flex-col items-center gap-3">
      <div className="spinner spinner-lg" aria-hidden="true" />
      <p className="text-sm text-gray-500 font-medium">{message}</p>
      <span className="sr-only">Loading dashboard content...</span>
    </div>
  </div>
);

// Helper function to format relative time (simplified)
const formatRelativeTime = (dateString) => {
  const date = new Date(dateString);
  const now = new Date();
  const diffInSeconds = Math.floor((now - date) / 1000);

  if (diffInSeconds < 60) return `${diffInSeconds} seconds ago`;
  const diffInMinutes = Math.floor(diffInSeconds / 60);
  if (diffInMinutes < 60) return `${diffInMinutes} minutes ago`;
  const diffInHours = Math.floor(diffInMinutes / 60);
  if (diffInHours < 24) return `${diffInHours} hours ago`;
  const diffInDays = Math.floor(diffInHours / 24);
  return `${diffInDays} days ago`;
};

// Helper function to format event date and time
const formatEventDateTime = (dateString, timeString) => {
  const date = new Date(dateString);
  if (timeString) {
    const [hours, minutes] = timeString.split(':');
    date.setHours(parseInt(hours, 10), parseInt(minutes, 10));
    return date.toLocaleString('en-US', { month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit', hour12: true });
  }
  return date.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
};

// Removed legacy renderActivityTitle; ActivitiesWidget handles its own copy

const AlumniDashboard = () => {
  const { showInfo } = useNotification();
  const { user, profile, loading: authLoading, userRole, getUserRole, approvalStatus: authApprovalStatus, isFullyApproved, isReadOnlyAccount, isBlocked } = useAuth();
  const { loading: approvalLoading, approvalStatus, isAdminLike, approvalFlags } = useApproval();
  const newsEnabled = useFeatureFlag('news_enabled');
  const location = useLocation();
  const navigate = useNavigate();
  const [dashboardData, setDashboardData] = useState({
    personalConnections: 0,
    totalAlumni: 0,
    upcomingEventsCount: 0,
    jobOpportunitiesCount: 0,
    unreadMessagesCount: 0,
    recentActivities: [],
    upcomingEventsList: [],
    jobRecommendationsList: [],
  });
  const [loading, setLoading] = useState(true);
  const role = userRole || (profile?.role || (typeof getUserRole === 'function' ? getUserRole() : 'alumni'));
  const isEmployer = role === 'employer';
  const isStudent = role === 'student';
  // Fix E: role-aware fallback so employers never see "Welcome back, Alumni!"
  const userNameFallback = isEmployer ? 'there' : (isStudent ? 'Student' : 'Alumni');
  const userName = profile?.full_name || user?.user_metadata?.full_name || user?.email || userNameFallback;
  const hasFetched = useRef(false);
  // eslint-disable-next-line no-unused-vars
  const isAdmin = role === 'admin' || role === 'super_admin';
  const effectiveApprovalStatus = authApprovalStatus || approvalFlags?.approvalStatus || approvalStatus;
  const isTrulyPending = effectiveApprovalStatus === 'pending';
  const isRestricted = isReadOnlyAccount || isBlocked;
  const isMountedRef = useRef(true);
  const { start: sloStart, end: sloEnd } = useSLOTracker('fetchDashboardData', 2000);

  useEffect(() => {
    isMountedRef.current = true;
    return () => {
      isMountedRef.current = false;
    };
  }, []);

  // Recent Activity now fully handled by <ActivitiesWidget />

  // Improved promiseWithTimeout with retry capability
  // eslint-disable-next-line no-unused-vars
  const promiseWithTimeout = useCallback((promise, ms, maxRetries = 2, timeoutError = new Error('Request timed out')) => {
    // First check if the input is a promise
    if (!promise || typeof promise.then !== 'function') {
      logger.error('Invalid promise passed to promiseWithTimeout:', promise);
      return Promise.resolve(promise); // Return a resolved promise with the value
    }

    // Function to create a timeout promise
    const createTimeout = () => new Promise((_, reject) => {
      const id = setTimeout(() => {
        clearTimeout(id);
        reject(timeoutError);
      }, ms);
    });

    // Function to attempt the promise with timeout and retry logic
    const attemptWithRetry = (retriesLeft) => {
      // Log retries
      if (maxRetries - retriesLeft > 0) {
        logger.log(`Retrying API call, attempt ${maxRetries - retriesLeft + 1} of ${maxRetries + 1}`);
      }

      return Promise.race([
        // Add catch handler safely to the promise to avoid unhandled rejections
        promise.then(result => result, err => {
          // If we have retries left and this is a network error or 429 (too many requests)
          if (retriesLeft > 0 && (err.message?.includes('network') || err.status === 429)) {
            logger.warn('Request failed, retrying...', err);
            // Exponential backoff - wait longer for each retry
            const backoffTime = 1000 * Math.pow(2, maxRetries - retriesLeft);
            return new Promise(resolve => {
              setTimeout(() => resolve(attemptWithRetry(retriesLeft - 1)), backoffTime);
            });
          }
          logger.error('Promise error:', err);
          throw err;
        }),
        createTimeout()
      ]);
    };

    return attemptWithRetry(maxRetries);
  }, []);

  // eslint-disable-next-line no-unused-vars
  const fetchConnectionsCount = useCallback(async (userId) => {
    if (!userId) return 0;
    try {
      const { count, error } = await supabase
        .from('connections')
        .select('id', { count: 'exact', head: true })
        .or(`requester_id.eq.${userId},recipient_id.eq.${userId}`)
        .eq('status', 'accepted');

      if (error) {
        throw error;
      }
      return count || 0;
    } catch (error) {
      logger.error('Error counting connections:', error);
      return 0;
    }
  }, []);

  const fetchDashboardData = useCallback(async () => {
    if (!user?.id) return;
    logger.log('AlumniDashboard: fetchDashboardData started.');
    if (!isMountedRef.current) return;
    setLoading(true);
    sloStart();

    try {
      // P1-4: 8s client-side timeout prevents indefinite spinner / screenshot timeout
      const rpcPromise = supabase.rpc('get_dashboard_summary_for_user', {
        p_user_id: user.id,
      });
      const timeoutPromise = new Promise((_, reject) =>
        setTimeout(() => reject(new Error('timeout')), 8000)
      );
      const { data, error } = await Promise.race([rpcPromise, timeoutPromise]);

      if (error) {
        logger.error('Error fetching dashboard summary:', error);
        toast.error('Failed to load dashboard data. Please try again.');
        sloEnd(false);
        return;
      }

      if (!data) {
        logger.warn('Dashboard summary RPC returned no data');
        sloEnd(true);
        return;
      }

      const counts = data.counts || {};

      if (isMountedRef.current) {
        setDashboardData(prev => ({
          ...prev,
          totalAlumni: counts.total_alumni ?? 0,
          personalConnections: counts.my_connections ?? 0,
          upcomingEventsCount: counts.upcoming_events ?? 0,
          jobOpportunitiesCount: counts.active_jobs ?? 0,
          unreadMessagesCount: counts.unread_messages ?? 0,
          upcomingEventsList: Array.isArray(data.upcoming_events_list) ? data.upcoming_events_list : [],
          jobRecommendationsList: Array.isArray(data.recommended_jobs_list) ? data.recommended_jobs_list : [],
        }));
      }
      sloEnd(true);
    } catch (error) {
      logger.error('Error fetching dashboard data:', error);
      sloEnd(false);
      if (error.message && error.message.includes('timeout')) {
        toast.error('Dashboard data is taking longer than expected to load. Some features may be limited.');
      } else if (error.message && error.message.includes('network')) {
        toast.error('Network issue detected. Please check your connection and try again.');
      } else {
        toast.error('Failed to load some dashboard data. Please try refreshing the page.');
      }
    } finally {
      if (isMountedRef.current) {
        setLoading(false);
      }
    }
  }, [user?.id]);

  const checkEventReminders = useCallback(async (userId) => {
    if (!userId) return;
    try {
      const lastCheck = localStorage.getItem(`lastEventCheck_${userId}`);
      const now = new Date();
      if (lastCheck && now.toDateString() === new Date(lastCheck).toDateString()) {
        return;
      }

      const { data: registrations, error: regError } = await supabase
        .from('event_attendees')
        .select('event_id')
        .eq('attendee_id', userId);

      if (regError) throw regError;
      if (!registrations || registrations.length === 0) {
        return;
      }

      const eventIds = registrations.map(reg => reg.event_id);

      const { data: events, error: eventsError } = await supabase
        .from('events')
        .select('id, title, start_date, start_time')
        .in('id', eventIds);

      if (eventsError) throw eventsError;

      const upcomingEvents = events.filter(event => {
        if (!event) return false;
        const eventDate = new Date(`${event.start_date}T${event.start_time || '00:00:00'}`);
        const diffHours = (eventDate.getTime() - now.getTime()) / (1000 * 60 * 60);
        return diffHours > 0 && diffHours <= 24;
      });

      if (upcomingEvents.length > 0) {
        const eventTitles = upcomingEvents.map(e => e.title).join(', ');
        const message = `Reminder: You have upcoming events within 24 hours: ${eventTitles}.`;
        showInfo(message, {
          duration: 10000,
          onClick: () => navigate('/events/my-registrations'),
          className: 'cursor-pointer',
        });
      }

      localStorage.setItem(`lastEventCheck_${userId}`, now.toISOString());
    } catch (error) {
      logger.error('Error checking event reminders:', error);
    }
  }, [showInfo, navigate]);

  useEffect(() => {
    if (user?.id && !authLoading && !hasFetched.current) {
      hasFetched.current = true;
      fetchDashboardData();
      checkEventReminders(user.id);
    } else if (!authLoading) {
      if (isMountedRef.current) {
        setLoading(false);
      }
    }
  }, [user?.id, authLoading, fetchDashboardData, checkEventReminders]);

  // P2-1: Real-time unread message count subscription
  useEffect(() => {
    if (!user?.id) return;

    const channel = supabase
      .channel('dashboard-unread-messages')
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'dm_messages',
        },
        async () => {
          try {
            const { data, error } = await supabase.rpc('get_unread_message_count', {
              p_user_id: user.id,
            });
            if (!error && isMountedRef.current) {
              setDashboardData(prev => ({ ...prev, unreadMessagesCount: data ?? 0 }));
            }
          } catch (e) {
            logger.error('Realtime unread count failed:', e);
          }
        }
      )
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [user?.id]);

  useEffect(() => {
    if (location.state?.showToast) {
      toast.success(location.state.message);
      window.history.replaceState({}, document.title);
    }
  }, [location.state]);

  if (authLoading) {
    return (
      <div className="p-6 bg-gray-50 min-h-screen">
        <div className="max-w-7xl mx-auto">
          <PageLoadingSpinner message="Loading your dashboard..." />
        </div>
      </div>
    );
  }

  return (
    <div className="p-4 md:p-6 bg-gray-50 min-h-screen">
      <div className="max-w-7xl mx-auto">
        <h1 className="text-2xl font-bold text-gray-800 mb-6">Welcome back, {userName}!</h1>

        {/* APR-01: Detailed approval status widget for pending students */}
        {!approvalLoading && !isAdminLike && isStudent && (
          <ApprovalStatusWidget profile={profile} approvalStatus={effectiveApprovalStatus} />
        )}

        {/* Browse-only banner for pending, not-fully-approved users - Fix C: now shown for employers too */}
        {!approvalLoading && approvalFlags && !isAdminLike && isTrulyPending && !isFullyApproved && (
          <div className="mb-6 alert alert-warning" role="alert">
            <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
              <div className="flex items-start">
                <div className="flex-shrink-0">
                  <svg className="h-5 w-5 text-amber-500" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
                    <path fillRule="evenodd" d="M8.485 2.495c.673-1.167 2.357-1.167 3.03 0l6.28 10.875c.673 1.167-.17 2.625-1.516 2.625H3.72c-1.347 0-2.189-1.458-1.515-2.625L8.485 2.495zM10 5a.75.75 0 01.75.75v3.5a.75.75 0 01-1.5 0v-3.5A.75.75 0 0110 5zm0 9a1 1 0 100-2 1 1 0 000 2z" clipRule="evenodd" />
                  </svg>
                </div>
                <div className="ml-3">
                  <h3 className="text-sm font-semibold text-amber-800">
                    {isEmployer ? 'Recruiter Account Pending Approval' : 'Account Pending Approval'}
                  </h3>
                  <p className="mt-1 text-sm text-amber-700">
                    {isEmployer
                      ? 'Your recruiter account is under review. Job posting and application management will be enabled once approved.'
                      : 'Your account is under review. Complete your profile to help speed up the approval process.'}
                  </p>
                </div>
              </div>
              <Link
                to="/profile"
                className="btn btn-sm bg-amber-600 hover:bg-amber-700 text-white whitespace-nowrap flex-shrink-0 self-start sm:self-center"
              >
                {isEmployer ? 'Complete Company Profile →' : 'Complete Profile →'}
              </Link>
            </div>
          </div>
        )}

        {/* Restricted account banner for blocked or read-only users */}
        {isRestricted && (
          <div className="mb-6 rounded-lg border border-red-200 bg-red-50 p-4" role="alert">
            <div className="flex items-start gap-3">
              <div className="flex-shrink-0">
                <svg className="h-5 w-5 text-red-600" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
                  <path fillRule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zM8.28 7.22a.75.75 0 00-1.06 1.06L8.94 10l-1.72 1.72a.75.75 0 101.06 1.06L10 11.06l1.72 1.72a.75.75 0 101.06-1.06L11.06 10l1.72-1.72a.75.75 0 00-1.06-1.06L10 8.94 8.28 7.22z" clipRule="evenodd" />
                </svg>
              </div>
              <div>
                <h3 className="text-sm font-semibold text-red-800">
                  {isBlocked ? 'Account Restricted' : 'Account in Read-Only Mode'}
                </h3>
                <p className="mt-1 text-sm text-red-700">
                  {isBlocked
                    ? 'Your account has been restricted by an administrator. You can view your past activity, but you cannot perform new actions. Contact support if you believe this is a mistake.'
                    : 'Your account is currently in read-only mode. You can view your past activity, but you cannot perform new actions. Contact your administrator for more information.'}
                </p>
              </div>
            </div>
          </div>
        )}

        {/* Latest Announcements — only when feature flag is enabled */}
        {newsEnabled && (
          <ErrorBoundary fallback={<div className="bg-white rounded-2xl border border-gray-100 p-6 mb-6 shadow-sm text-sm text-gray-500">Announcements unavailable</div>}>
            <NewsWidget />
          </ErrorBoundary>
        )}

        {/* Welcome Guide for first-time users — hidden for restricted accounts */}
        {!isRestricted && <WelcomeGuide className="mb-6" />}

        {/* Quick Actions — hidden for restricted accounts */}
        {!isRestricted && <QuickActions className="mb-6 md:hidden" />}

        {loading ? (
          <div className="flex items-center justify-center py-8 mb-6" role="status">
            <div className="spinner spinner-md" aria-hidden="true" />
            <span className="sr-only">Loading stats...</span>
          </div>
        ) : (
          <React.Fragment>
            {/* Stats Cards — Fix A: role-specific KPIs for employer vs alumni/student */}
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-6 mb-6 page-enter">
              {isEmployer ? (
                // Employer KPI cards: hiring pipeline metrics
                <>
                  <div className="glass-card p-4 flex items-center" role="status" aria-label={`Active Job Postings: ${dashboardData.jobOpportunitiesCount}`}>
                    <div className="bg-blue-100 rounded-full p-3 mr-4">
                      <BriefcaseIcon className="w-6 h-6 text-ocean-600" aria-hidden="true" />
                    </div>
                    <div>
                      <p className="text-sm text-gray-600">Active Job Postings</p>
                      <p className="text-2xl font-bold text-gray-900">{dashboardData.jobOpportunitiesCount}</p>
                    </div>
                  </div>

                  <div className="glass-card p-4 flex items-center" role="status" aria-label={`Alumni Network: ${dashboardData.totalAlumni}`}>
                    <div className="bg-green-100 rounded-full p-3 mr-4">
                      <ClipboardDocumentCheckIcon className="w-6 h-6 text-emerald-600" aria-hidden="true" />
                    </div>
                    <div>
                      <p className="text-sm text-gray-600">Alumni Network</p>
                      <p className="text-2xl font-bold text-gray-900">{dashboardData.totalAlumni}</p>
                    </div>
                  </div>

                  <div className="glass-card p-4 flex items-center" role="status" aria-label={`Your Connections: ${dashboardData.personalConnections}`}>
                    <div className="bg-amber-100 rounded-full p-3 mr-4">
                      <DocumentIcon className="w-6 h-6 text-amber-600" aria-hidden="true" />
                    </div>
                    <div>
                      <p className="text-sm text-gray-600">Your Connections</p>
                      <p className="text-2xl font-bold text-gray-900">{dashboardData.personalConnections}</p>
                    </div>
                  </div>

                  <div className="glass-card p-4 flex items-center" role="status" aria-label={`Upcoming Events: ${dashboardData.upcomingEventsCount}`}>
                    <div className="bg-orange-100 rounded-full p-3 mr-4">
                      <CalendarIcon className="w-6 h-6 text-orange-600" aria-hidden="true" />
                    </div>
                    <div>
                      <p className="text-sm text-gray-600">Upcoming Events</p>
                      <p className="text-2xl font-bold text-gray-900">{dashboardData.upcomingEventsCount}</p>
                    </div>
                  </div>
                </>
              ) : (
                // Alumni / Student KPI cards
                <>
                  <div className="glass-card p-4 flex items-center" role="status" aria-label={`Total Alumni: ${dashboardData.totalAlumni}`}>
                    <div className="bg-ocean-100 rounded-full p-3 mr-4">
                      <UsersIcon className="w-6 h-6 text-ocean-600" aria-hidden="true" />
                    </div>
                    <div>
                      <p className="text-sm text-gray-600">Total Alumni</p>
                      <p className="text-2xl font-bold text-gray-900">{dashboardData.totalAlumni}</p>
                    </div>
                  </div>

                  <div className="glass-card p-4 flex items-center" role="status" aria-label={`Upcoming Events: ${dashboardData.upcomingEventsCount}`}>
                    <div className="bg-green-100 rounded-full p-3 mr-4">
                      <CalendarIcon className="w-6 h-6 text-emerald-600" aria-hidden="true" />
                    </div>
                    <div>
                      <p className="text-sm text-gray-600">Upcoming Events</p>
                      <p className="text-2xl font-bold text-gray-900">{dashboardData.upcomingEventsCount}</p>
                    </div>
                  </div>

                  <div className="glass-card p-4 flex items-center" role="status" aria-label={`Job Opportunities: ${dashboardData.jobOpportunitiesCount}`}>
                    <div className="bg-orange-100 rounded-full p-3 mr-4">
                      <BriefcaseIcon className="w-6 h-6 text-orange-600" aria-hidden="true" />
                    </div>
                    <div>
                      <p className="text-sm text-gray-600">Job Opportunities</p>
                      <p className="text-2xl font-bold text-gray-900">{dashboardData.jobOpportunitiesCount}</p>
                    </div>
                  </div>

                  <div className="glass-card p-4 flex items-center" role="status" aria-label={`Connections: ${dashboardData.personalConnections}`}>
                    <div className="bg-purple-100 rounded-full p-3 mr-4">
                      <UsersIcon className="w-6 h-6 text-purple-600" aria-hidden="true" />
                    </div>
                    <div>
                      <p className="text-sm text-gray-600">Connections</p>
                      <p className="text-2xl font-bold text-gray-900">{dashboardData.personalConnections}</p>
                    </div>
                  </div>
                </>
              )}
            </div>

            {/* Main Content Area */}
            <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mb-6">
              {/* Left Column: Widgets */}
              <div className="lg:col-span-2 space-y-6">
                {/* Fix B: MyGroupsWidget hidden for employers — they have no group access */}
                {!isEmployer && <MyGroupsWidget />}

                {/* PLM-09: Drive deadlines widget for students and alumni */}
                {(isStudent || role === 'alumni') && <DriveDeadlinesWidget />}

                {/* Recent Activities - Widget */}
                <ActivitiesWidget />

                {/* Alumni Referral Summary — only for alumni role */}
                {role === 'alumni' && !isRestricted && (
                  <ErrorBoundary fallback={<div className="bg-white rounded-2xl border border-gray-100 p-6 shadow-sm text-sm text-gray-500">Referral summary unavailable</div>}>
                    <AlumniReferralSummarySection />
                  </ErrorBoundary>
                )}
              </div>

              {/* Right Column: Upcoming Events and Job Recommendations */}
              <div className="space-y-6">
                {/* Upcoming Events */}
                <div className="glass-card rounded-lg p-6">
                  <h3 className="text-lg font-semibold text-gray-900 mb-4">Upcoming Events</h3>
                  <div className="space-y-3">
                    {dashboardData.upcomingEventsList.length > 0 ? dashboardData.upcomingEventsList.map((event) => (
                      <Link to={`/events/${event.id}`} key={event.id} className="block p-3 bg-ocean-50 rounded-lg hover:bg-ocean-100">
                        <h4 className="font-medium text-gray-900 text-sm">{event.title}</h4>
                        <p className="text-xs text-gray-600">{event.location}</p>
                        <p className="text-xs text-ocean-600 font-medium">{formatEventDateTime(event.start_date, event.start_time)}</p>
                      </Link>
                    )) :
                    <div className="text-center py-4">
                      <div className="w-12 h-12 bg-ocean-50 rounded-full flex items-center justify-center mx-auto mb-3">
                        <CalendarIcon className="w-6 h-6 text-blue-400" />
                      </div>
                      <h4 className="text-md font-semibold text-gray-700">No Upcoming Events</h4>
                      <p className="text-sm text-gray-500 mt-1">Check the events page for new listings.</p>
                    </div>}
                  </div>
                  <div className="mt-4">
                    <Link
                      to="/events"
                      className="btn-ocean-outline w-full py-2 px-4 rounded-lg text-center block text-sm"
                    >
                      View All Events
                    </Link>
                  </div>
                </div>

                {/* Fix F: Employer sees My Job Postings; others see Recommended Jobs */}
                {isEmployer ? (
                  <div className="glass-card rounded-lg p-6">
                    <h3 className="text-lg font-semibold text-gray-900 mb-4">My Job Postings</h3>
                    <div className="space-y-3">
                      {dashboardData.jobRecommendationsList.length > 0 ? (
                        dashboardData.jobRecommendationsList.map((job) => (
                          <Link to={`/jobs/${job.id}`} key={job.id} className="block p-3 bg-ocean-50 rounded-lg hover:bg-ocean-100">
                            <div className="flex items-start justify-between gap-2">
                              <div className="min-w-0">
                                <h4 className="font-medium text-gray-900 text-sm truncate">{job.title}</h4>
                                <p className="text-xs text-gray-600">{job.location}</p>
                              </div>
                              <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-green-100 text-green-700 shrink-0">
                                Active
                              </span>
                            </div>
                            <p className="text-xs text-gray-500 mt-1">{formatRelativeTime(job.created_at)}</p>
                          </Link>
                        ))
                      ) : (
                        <div className="text-center py-6">
                          <div className="w-12 h-12 bg-ocean-50 rounded-full flex items-center justify-center mx-auto mb-3">
                            <BriefcaseIcon className="w-6 h-6 text-blue-400" />
                          </div>
                          <h4 className="text-sm font-semibold text-gray-700">No active job postings</h4>
                          <p className="text-xs text-gray-500 mt-1">Post your first job to start receiving applications.</p>
                        </div>
                      )}
                    </div>
                    <div className="mt-4 flex flex-col space-y-2">
                      <Link
                        to="/jobs/create"
                        className="btn-ocean-fill w-full py-2 px-4 rounded-lg text-center block text-sm"
                      >
                        + Post a New Job
                      </Link>
                      <Link
                        to="/jobs"
                        className="btn-ocean-outline w-full py-2 px-4 rounded-lg text-center block text-sm"
                      >
                        Manage All Postings
                      </Link>
                    </div>
                  </div>
                ) : (
                  <div className="glass-card rounded-lg p-6">
                    <h3 className="text-lg font-semibold text-gray-900 mb-4">Recommended Jobs</h3>
                    <div className="space-y-3">
                      {dashboardData.jobRecommendationsList.length > 0 ? dashboardData.jobRecommendationsList.map((job) => (
                        <Link to={`/jobs/${job.id}`} key={job.id} className="block p-3 bg-emerald-50 rounded-lg hover:bg-emerald-100">
                          <h4 className="font-medium text-gray-900 text-sm">{job.title}</h4>
                          <p className="text-xs text-gray-600">{job.company_name} - {job.location}</p>
                          <div className="flex justify-between items-center mt-1">
                            <p className="text-xs text-emerald-600 font-medium">{job.salary_range || 'Not specified'}</p>
                            <p className="text-xs text-gray-500">{formatRelativeTime(job.created_at)}</p>
                          </div>
                        </Link>
                      )) : (
                        <div className="text-center py-4">
                          <div className="w-12 h-12 bg-emerald-50 rounded-full flex items-center justify-center mx-auto mb-3">
                            <BriefcaseIcon className="w-6 h-6 text-green-400" />
                          </div>
                          <h4 className="text-md font-semibold text-gray-700">No Recommended Jobs</h4>
                          <p className="text-sm text-gray-500 mt-1">Explore the job portal for opportunities.</p>
                        </div>
                      )}
                    </div>
                    <div className="mt-4 flex flex-col space-y-2">
                      <Link
                        to="/jobs"
                        className="btn-ocean-outline w-full py-2 px-4 rounded-lg text-center block text-sm"
                      >
                        Browse All Jobs
                      </Link>
                      <Link
                        to="/my-applications"
                        className="text-ocean-600 hover:text-ocean-800 text-center block text-sm"
                      >
                        View My Applications
                      </Link>
                    </div>
                  </div>
                )}


              </div>
            </div>
          </React.Fragment>
        )}
      </div> {/* This closes the main grid <div className="grid grid-cols-1 lg:grid-cols-3 gap-6"> */}

      {/* Quick Action Buttons - Role-Gated — hidden for restricted accounts */}
      {!isRestricted && (
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          {(() => {
          // Define all possible quick actions with role requirements
          const ALL_QUICK_ACTIONS = [
            // Alumni + Student
            { icon: UsersIcon, label: 'Find Alumni', href: '/directory', roles: ['alumni', 'student'], color: 'text-ocean-500' },
            { icon: AcademicCapIcon, label: 'Find Mentor', href: '/mentorship', roles: ['alumni', 'student'], color: 'text-purple-500' },

            // Alumni only
            { icon: CalendarIcon, label: 'Create Event', href: '/events/create', roles: ['alumni'], color: 'text-green-500' },
            { icon: ChatBubbleLeftRightIcon, label: 'Join Groups', href: '/groups', roles: ['alumni'], color: 'text-orange-500' },

            // Alumni + Student (job applications)
            { icon: ClipboardDocumentCheckIcon, label: 'My Applications', href: '/my-applications', roles: ['alumni', 'student'], color: 'text-orange-500' },

            // Employer only
            { icon: BriefcaseIcon, label: 'Post Job', href: '/jobs/create', roles: ['employer'], color: 'text-blue-500' },
            // Route contract: employers manage applications from their job cards on /jobs.
            { icon: ClipboardDocumentCheckIcon, label: 'Manage Jobs', href: '/jobs', roles: ['employer'], color: 'text-green-500' },

            // Admin + Super Admin
            { icon: AcademicCapIcon, label: 'Mentorship Admin', href: '/admin/mentor-approvals', roles: ['admin', 'super_admin'], color: 'text-ocean-600', special: true },
          ];

          // Filter actions by current user role
          const visibleActions = ALL_QUICK_ACTIONS.filter(action =>
            action.roles.includes(role)
          );

          return visibleActions.map((action) => {
            const Icon = action.icon;
            const cardClass = action.special
              ? 'glass-card rounded-lg p-4 text-center card-hover border border-ocean-200 bg-ocean-50/60'
              : 'glass-card rounded-lg p-4 text-center card-hover';

            return (
              <Link key={action.href} to={action.href} className={cardClass}>
                <Icon className={`w-8 h-8 ${action.color} mx-auto mb-2`} />
                <p className={`text-sm ${action.special ? 'font-semibold' : 'font-medium'} text-gray-900`}>
                  {action.label}
                </p>
                {action.special && (
                  <p className="mt-1 text-xs text-gray-600">Review & approve mentors</p>
                )}
              </Link>
            );
          });
        })()}
      </div>
      )}

      {/* GRA-01: Alumni conversion prompt for graduated students */}
      <AlumniConversionPrompt />
    </div>
  );
};

export default AlumniDashboard;

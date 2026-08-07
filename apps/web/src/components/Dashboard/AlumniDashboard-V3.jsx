import React, { useEffect, useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { useAuth } from '../../contexts/AuthContext';
import { useMentorshipSummary } from '../../hooks/useMentorshipSummary';
import { getDashboardSummaryForUser } from '../../api/dashboard';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import {
  UsersIcon,
  AcademicCapIcon,
  BriefcaseIcon,
  ArrowUpIcon,
  MinusIcon,
  ClockIcon,
  CheckCircleIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
import ProfileCompletenessCard from './ProfileCompletenessCard';
import AlumniAtCompanyCard from './AlumniAtCompanyCard';
import PeopleYouMayKnowCard from './PeopleYouMayKnowCard';
import CareerTrajectoryJobs from './CareerTrajectoryJobs';
import JobDeadlineAlerts from './JobDeadlineAlerts';
import NewsWidget from './NewsWidget';
import { ErrorBoundary } from '../shared/ErrorBoundary';
import './alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';

/**
 * Alumni Dashboard — V3 Floating Template
 *
 * Matches the locked design direction from prototypes/sidebar-theme-picker-studio.html:
 * - Floating 24px radius sidebar
 * - Plus Jakarta Sans typography
 * - Light/Night dynamic tokens via brand-tokens.css
 * - User-selectable accent colors (Pure Black / Linear Blue / Corporate Navy)
 *
 * Data sources:
 * - Stats: getDashboardSummaryForUser
 * - Mentorship requests: useMentorshipSummary hook
 */

const formatRelativeTime = (dateString) => {
  const date = new Date(dateString);
  const now = new Date();
  const diffInSeconds = Math.floor((now - date) / 1000);
  if (diffInSeconds < 60) return `${diffInSeconds}s ago`;
  const diffInMinutes = Math.floor(diffInSeconds / 60);
  if (diffInMinutes < 60) return `${diffInMinutes}m ago`;
  const diffInHours = Math.floor(diffInMinutes / 60);
  if (diffInHours < 24) return `${diffInHours}h ago`;
  const diffInDays = Math.floor(diffInHours / 24);
  return `${diffInDays}d ago`;
};

const statusBadge = (status, t) => {
  const map = {
    pending: { label: t('dashboard.statusPending'), class: 'fc-status-pending' },
    accepted: { label: t('dashboard.statusActive'), class: 'fc-status-success' },
    active: { label: t('dashboard.statusActive'), class: 'fc-status-success' },
    rejected: { label: t('dashboard.statusRejected'), class: 'fc-status-error' },
    cancelled: { label: t('dashboard.statusCancelled'), class: 'fc-status-muted' },
  };
  return map[status] || { label: status || t('dashboard.statusUnknown'), class: 'fc-status-muted' };
};

export default function AlumniDashboardV3() {
  const { t } = useTranslation();
  const { user, profile } = useAuth();
  const navigate = useNavigate();
  const userName = profile?.full_name || user?.email || 'Alumni';


  const [summary, setSummary] = useState(null);
  const [summaryLoading, setSummaryLoading] = useState(true);
  const [summaryError, setSummaryError] = useState(null);

  const {
    loading: mentorshipLoading,
    error: mentorshipError,
    requests,
    relationships,
  } = useMentorshipSummary();

  useEffect(() => {
    let isMounted = true;
    async function fetchSummary() {
      if (!user?.id) return;
      setSummaryLoading(true);
      setSummaryError(null);
      try {
        const rpcPromise = getDashboardSummaryForUser(user.id);
        const timeoutPromise = new Promise((_, reject) =>
          setTimeout(() => reject(new Error('timeout')), 15000)
        );
        const data = await Promise.race([rpcPromise, timeoutPromise]);
        if (!isMounted) return;
        setSummary(data || {});
      } catch (err) {
        if (!isMounted) return;
        logger.error('AlumniDashboardV3 summary error:', err);
        setSummaryError(err);
        toast.error(t('dashboard.failedToLoad'));
      } finally {
        if (isMounted) setSummaryLoading(false);
      }
    }
    fetchSummary();
    return () => {
      isMounted = false;
    };
  }, [user?.id, t]);

  const counts = summary?.counts || {};
  const totalAlumni = counts.total_alumni ?? 0;
  const activeMentors = useMemo(
    () => (relationships || []).filter((r) => r && r.status === 'active').length,
    [relationships]
  );
  const openJobs = counts.active_jobs ?? 0;

  const upcomingEvents = summary?.upcoming_events_list || [];
  const recommendedJobs = summary?.recommended_jobs_list || [];

  const isLoading = summaryLoading || mentorshipLoading;
  const hasError = summaryError || mentorshipError;

  return (
    <ErrorBoundary
      fallback={(error, retry) => (
        <div className="v3-card" role="alert" aria-live="assertive" style={{ margin: '20px 0' }}>
          <div className="v3-card-header">
            <h2>{t('dashboard.errorTitle', { defaultValue: 'Something went wrong' })}</h2>
          </div>
          <p style={{ color: '#4b5563', marginBottom: '16px' }}>
            {t('dashboard.errorMessage', {
              defaultValue:
                'An unexpected error occurred while loading the dashboard. You can try again, or reload the page if the problem persists.',
            })}
          </p>
          <div style={{ display: 'flex', gap: '12px', flexWrap: 'wrap' }}>
            <button
              onClick={retry}
              aria-label="Retry loading the alumni dashboard"
              className="px-4 py-2 bg-ocean-600 text-white rounded-lg hover:bg-ocean-700 transition-colors"
            >
              {t('dashboard.retry', { defaultValue: 'Try Again' })}
            </button>
            <button
              onClick={() => window.location.reload()}
              aria-label="Reload the page"
              className="px-4 py-2 border border-gray-300 text-gray-700 rounded-lg hover:bg-gray-50 transition-colors"
            >
              {t('dashboard.reload', { defaultValue: 'Reload Page' })}
            </button>
          </div>
        </div>
      )}
    >
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('dashboard.welcomeBack', { name: userName.split(' ')[0] || 'Alumni' })}</h1>
        <p>{t('dashboard.subtitleToday')}</p>
      </header>
      {hasError && !isLoading && (
        <div className="fc-error-banner" role="alert" aria-live="assertive">
          <ExclamationCircleIcon className="fc-error-icon" aria-hidden="true" />
          <span>{t('dashboard.someDataNotLoaded')}</span>
          <button
            onClick={() => window.location.reload()}
            aria-label="Retry loading dashboard data"
            className="ml-3 px-3 py-1 text-sm rounded-lg bg-ocean-600 text-white hover:bg-ocean-700 transition-colors"
          >
            Retry
          </button>
        </div>
      )}

      {/* Feature J1: Profile Strength — top of dashboard for immediate visibility */}
      <div style={{ marginBottom: '20px', maxWidth: '420px' }}>
        <ProfileCompletenessCard onNavigateToProfile={() => navigate('/profile')} />
      </div>

      <section className="v3-stats-grid" data-testid="alumni-stats-grid">
        <div className="v3-stat-card">
          <div className="v3-stat-icon teal">
            <UsersIcon />
          </div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">{t('dashboard.totalAlumni')}</div>
            <div className="v3-stat-value">
              {isLoading ? '—' : totalAlumni.toLocaleString()}
            </div>
            <div className="v3-stat-change up">
              <ArrowUpIcon /> {t('dashboard.growingNetwork')}
            </div>
          </div>
        </div>

        <div className="v3-stat-card">
          <div className="v3-stat-icon purple">
            <AcademicCapIcon />
          </div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">{t('dashboard.activeMentors')}</div>
            <div className="v3-stat-value">
              {isLoading ? '—' : activeMentors}
            </div>
            <div className="v3-stat-change up">
              <ArrowUpIcon /> {t('dashboard.mentorshipLive')}
            </div>
          </div>
        </div>

        <div className="v3-stat-card">
          <div className="v3-stat-icon amber">
            <BriefcaseIcon />
          </div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">{t('dashboard.openJobs')}</div>
            <div className="v3-stat-value">
              {isLoading ? '—' : openJobs}
            </div>
            <div className="v3-stat-change neutral">
              <MinusIcon /> {t('dashboard.activePostings')}
            </div>
          </div>
        </div>
      </section>

      {/* Feature E2 + K2: Alumni discovery widgets — side by side on desktop */}
      <div style={{
        display: 'grid',
        gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))',
        gap: '20px',
        marginBottom: '20px',
      }}>
        <AlumniAtCompanyCard />
        <PeopleYouMayKnowCard />
      </div>

      {/* Feature A4: Career trajectory jobs */}
      <div style={{ marginBottom: '20px', maxWidth: '500px' }}>
        <CareerTrajectoryJobs />
      </div>

      {/* Job deadline alerts — closing soon */}
      <div style={{ marginBottom: '20px', maxWidth: '500px' }}>
        <JobDeadlineAlerts />
      </div>

      {/* Latest news widget */}
      <div style={{ marginBottom: '20px', maxWidth: '500px' }}>
        <NewsWidget />
      </div>

      <div className="fc-dashboard-content">
        <section className="v3-card">
          <div className="v3-card-header">
            <h2>{t('dashboard.mentorshipRequests')}</h2>
            <Link to="/mentorship" className="fc-card-link" aria-label="View all mentorship requests">{t('dashboard.viewAll')} →</Link>
          </div>

          {isLoading ? (
            <div className="fc-skeleton-list">
              <div className="fc-skeleton-row" />
              <div className="fc-skeleton-row" />
              <div className="fc-skeleton-row" />
            </div>
          ) : requests.length === 0 ? (
            <div className="fc-empty-state">
              <CheckCircleIcon className="fc-empty-icon" />
              <div className="fc-empty-title">{t('dashboard.noPendingRequests')}</div>
              <div className="fc-empty-text">
                {t('dashboard.noPendingRequestsDesc')}
              </div>
            </div>
          ) : (
            <div className="fc-request-list">
              {requests.map((req) => {
                const badge = statusBadge(req.status, t);
                return (
                  <div key={req.id} className="fc-request-row">
                    <div className="fc-request-avatar">
                      {req.status === 'pending' ? '?' : 'M'}
                    </div>
                    <div className="fc-request-info">
                      <div className="fc-request-title">
                        {req.status === 'pending'
                          ? 'Request sent to mentor'
                          : `Mentorship ${req.status}`}
                      </div>
                      <div className="fc-request-meta">
                        Sent {formatRelativeTime(req.created_at)}
                      </div>
                    </div>
                    <span className={`fc-status-pill ${badge.class}`}>
                      {badge.label}
                    </span>
                  </div>
                );
              })}
            </div>
          )}
        </section>

        <section className="v3-card">
          <div className="v3-card-header">
            <h2>{t('dashboard.jobRecommendations')}</h2>
            <Link to="/jobs" className="fc-card-link" aria-label="Browse all job recommendations">{t('dashboard.browseAll')} →</Link>
          </div>

          {isLoading ? (
            <div className="fc-skeleton-list">
              <div className="fc-skeleton-row" />
              <div className="fc-skeleton-row" />
            </div>
          ) : recommendedJobs.length === 0 ? (
            <div className="fc-empty-state">
              <BriefcaseIcon className="fc-empty-icon" />
              <div className="fc-empty-title">{t('dashboard.noJobRecommendations')}</div>
              <div className="fc-empty-text">
                {t('dashboard.noJobRecommendationsDesc')}
              </div>
            </div>
          ) : (
            <div className="fc-job-list">
              {recommendedJobs.slice(0, 3).map((job, idx) => (
                <div key={idx} className="fc-job-row">
                  <div className="fc-job-info">
                    <div className="fc-job-title">{job.title || t('dashboard.openPosition')}</div>
                    <div className="fc-job-meta">
                      {job.company || 'ForgeCircle Partner'} · {job.location || 'Remote'}
                    </div>
                  </div>
                  <span className="fc-status-pill fc-status-success">{t('dashboard.open')}</span>
                </div>
              ))}
            </div>
          )}
        </section>

        <section className="v3-card" style={{ gridColumn: '1 / -1' }}>
          <div className="v3-card-header">
            <h2>{t('dashboard.upcomingEvents')}</h2>
            <Link to="/events" className="fc-card-link" aria-label="View calendar">{t('dashboard.seeCalendar')} →</Link>
          </div>

          {isLoading ? (
            <div className="fc-skeleton-list">
              <div className="fc-skeleton-row" />
              <div className="fc-skeleton-row" />
            </div>
          ) : upcomingEvents.length === 0 ? (
            <div className="fc-empty-state">
              <ClockIcon className="fc-empty-icon" />
              <div className="fc-empty-title">{t('dashboard.noUpcomingEvents')}</div>
              <div className="fc-empty-text">
                {t('dashboard.noUpcomingEventsDesc')}
              </div>
            </div>
          ) : (
            <div className="fc-event-list">
              {upcomingEvents.slice(0, 3).map((event, idx) => (
                <div key={idx} className="fc-event-row">
                  <div className="fc-event-date">
                    <div className="fc-event-month">
                      {event.start_date
                        ? new Date(event.start_date).toLocaleString('en-US', {
                            month: 'short',
                          })
                        : t('dashboard.tbd')}
                    </div>
                    <div className="fc-event-day">
                      {event.start_date
                        ? new Date(event.start_date).getDate()
                        : '—'}
                    </div>
                  </div>
                  <div className="fc-event-info">
                    <div className="fc-event-title">{event.title || t('dashboard.alumniEvent')}</div>
                    <div className="fc-event-meta">
                      {event.start_date
                        ? new Date(event.start_date).toLocaleDateString('en-US', {
                            weekday: 'short',
                            month: 'long',
                            day: 'numeric',
                          })
                        : t('dashboard.dateTBD')}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </section>
      </div>
    </div>
    </ErrorBoundary>
  );
}

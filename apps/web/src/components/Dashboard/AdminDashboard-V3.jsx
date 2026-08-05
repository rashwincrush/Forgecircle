import React, { useEffect, useState, useCallback } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useMentorshipSummary } from '../../hooks/useMentorshipSummary';
import { getDashboardSummaryForUser, getAlumniEngagementScores, getCohortTracking } from '../../api/dashboard';
import { fetchOutcomeLeadershipSummary } from '../../api/admin';
import { fetchExpiredJobsAdmin } from '../../api/jobs';
import logger from '../../utils/logger';
import { Link } from 'react-router-dom';
import {
  UsersIcon,
  BriefcaseIcon,
  DocumentCheckIcon,
  ArrowPathIcon,
  ExclamationCircleIcon,
  ChartBarIcon,
  TrophyIcon,
  ClockIcon,
} from '@heroicons/react/24/outline';
import './alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';
import TenantOwnerSetupBanner from './TenantOwnerSetupBanner';
import { Breadcrumbs } from '../common/Breadcrumbs';

export default function AdminDashboardV3() {
  const { user, profile } = useAuth();
  const userName = profile?.full_name || user?.email || 'Program Admin';

  const [summary, setSummary] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [lastUpdated, setLastUpdated] = useState(null);
  const [leadershipSummary, setLeadershipSummary] = useState(null);
  const [cohortTracking, setCohortTracking] = useState(null);
  const [engagementScores, setEngagementScores] = useState(null);
  const [expiredJobs, setExpiredJobs] = useState(null);

  const { loading: mentorshipLoading, error: mentorshipError } = useMentorshipSummary();

  const fetchSummary = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setError(null);
    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(new Error('timeout')), 8000);
    try {
      const data = await getDashboardSummaryForUser(user.id, { signal: controller.signal });
      setSummary(data || {});
      setLastUpdated(new Date());

      // Fetch additional admin analytics (fire-and-forget, don't block main dashboard)
      fetchOutcomeLeadershipSummary()
        .then((res) => { if (res?.data) setLeadershipSummary(res.data); })
        .catch((e) => logger.warn('Leadership summary fetch failed:', e));

      getCohortTracking()
        .then((d) => setCohortTracking(d))
        .catch((e) => logger.warn('Cohort tracking fetch failed:', e));

      getAlumniEngagementScores(null, 10)
        .then((d) => setEngagementScores(d))
        .catch((e) => logger.warn('Engagement scores fetch failed:', e));

      fetchExpiredJobsAdmin({ limit: 5 })
        .then((d) => setExpiredJobs(d))
        .catch((e) => logger.warn('Expired jobs fetch failed:', e));
    } catch (err) {
      logger.error('AdminDashboardV3 summary error:', err);
      setError(err);
    } finally {
      clearTimeout(timeoutId);
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchSummary();
  }, [fetchSummary]);

  const counts = summary?.counts || {};
  const isLoading = loading || mentorshipLoading;
  const hasError = error || mentorshipError;
  const dataUnavailable = hasError && !isLoading;
  const timeStr = lastUpdated ? lastUpdated.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) : null;

  const displayValue = (val, formatter = (v) => v) => {
    if (isLoading) return '—';
    if (dataUnavailable) return 'Unavailable';
    return formatter(val ?? 0);
  };

  return (
    <div>
      <Breadcrumbs items={[{ label: 'Home', href: '/dashboard' }, { label: 'Admin Dashboard' }]} />
      <header className="v3-dashboard-page-header">
        <h1>{`Welcome back, ${userName.split(' ')[0] || 'Program Admin'}`}</h1>
        <p>Administration overview and pending actions.</p>
      </header>
      <TenantOwnerSetupBanner />
      {dataUnavailable && (
        <div className="fc-error-banner" role="alert" aria-live="assertive">
          <ExclamationCircleIcon className="fc-error-icon" />
          <span>Some dashboard data could not load.</span>
          <button
            onClick={fetchSummary}
            className="ml-auto text-sm font-medium underline hover:no-underline flex items-center gap-1"
            aria-label="Retry loading dashboard data"
          >
            <ArrowPathIcon className="w-4 h-4" />
            Retry
          </button>
        </div>
      )}

      <section className="v3-stats-grid">
        <div className="v3-stat-card" data-testid="stat-card">
          <div className="v3-stat-icon teal"><UsersIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Total Users</div>
            <div className="v3-stat-value" data-testid="stat-value">
              {displayValue(counts.total_users ?? counts.total_alumni, (v) => v.toLocaleString())}
            </div>
            {timeStr && !dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#64748b' }}>Last updated {timeStr}</div>
            )}
            {dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#64748b' }}>Data could not be retrieved</div>
            )}
          </div>
        </div>
        <div className="v3-stat-card" data-testid="stat-card">
          <div className="v3-stat-icon purple"><DocumentCheckIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Pending Approvals</div>
            <div className="v3-stat-value" data-testid="stat-value">
              {displayValue(counts.pending_approvals)}
            </div>
            {timeStr && !dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#64748b' }}>Last updated {timeStr}</div>
            )}
            {dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#64748b' }}>Data could not be retrieved</div>
            )}
          </div>
        </div>
        <div className="v3-stat-card" data-testid="stat-card">
          <div className="v3-stat-icon amber"><BriefcaseIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Open Jobs</div>
            <div className="v3-stat-value" data-testid="stat-value">
              {displayValue(counts.active_jobs)}
            </div>
            {timeStr && !dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#64748b' }}>Last updated {timeStr}</div>
            )}
            {dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#64748b' }}>Data could not be retrieved</div>
            )}
          </div>
        </div>
      </section>

      <div className="fc-dashboard-content">
        <section className="v3-card">
          <div className="v3-card-header"><h2>Admin Worklist</h2></div>
          {isLoading ? (
            <div className="fc-skeleton-list"><div className="fc-skeleton-row" /><div className="fc-skeleton-row" /></div>
          ) : dataUnavailable ? (
            <div className="fc-empty-state">
              <ExclamationCircleIcon className="fc-empty-icon" style={{ color: '#64748b' }} />
              <div className="fc-empty-title">Partially available</div>
              <div className="fc-empty-text">
                Some data could not be loaded.
                <button onClick={fetchSummary} className="ml-2 text-sm font-medium underline hover:no-underline">Retry</button>
              </div>
            </div>
          ) : (counts.pending_approvals ?? 0) > 0 ? (
            <div className="fc-job-list">
              <Link to="/admin/users?status=pending" className="fc-job-row fc-clickable-row">
                <div className="fc-job-info">
                  <div className="fc-job-title">{counts.pending_approvals} pending approval{counts.pending_approvals === 1 ? '' : 's'}</div>
                  <div className="fc-job-meta">Review and approve new user registrations</div>
                </div>
                <span className="fc-status-pill fc-status-pending">Pending</span>
              </Link>
            </div>
          ) : (
            <div className="fc-empty-state">
              <DocumentCheckIcon className="fc-empty-icon" />
              <div className="fc-empty-title">No pending items</div>
              <div className="fc-empty-text">
                The worklist is clear. Check back for approvals.
                {timeStr && <span style={{ display: 'block', marginTop: '0.25rem', fontSize: '0.75rem', color: '#64748b' }}>Last checked {timeStr}</span>}
              </div>
            </div>
          )}
        </section>

        {/* Leadership Summary */}
        {leadershipSummary && (
          <section className="v3-card">
            <div className="v3-card-header">
              <h2 style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <ChartBarIcon className="w-5 h-5 text-ocean-600" />
                Leadership Summary
              </h2>
            </div>
            <div className="v3-stats-grid" style={{ gridTemplateColumns: 'repeat(auto-fit, minmax(140px, 1fr))' }}>
              {Object.entries(leadershipSummary).slice(0, 8).map(([key, val]) => (
                <div key={key} className="v3-stat-card" style={{ padding: '12px' }}>
                  <div className="v3-stat-content">
                    <div className="v3-stat-label" style={{ fontSize: '0.7rem' }}>
                      {key.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase())}
                    </div>
                    <div className="v3-stat-value" style={{ fontSize: '1.25rem' }}>
                      {typeof val === 'number' ? val.toLocaleString() : String(val ?? '—')}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </section>
        )}

        {/* Alumni Engagement Leaderboard */}
        {engagementScores && Array.isArray(engagementScores) && engagementScores.length > 0 && (
          <section className="v3-card">
            <div className="v3-card-header">
              <h2 style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <TrophyIcon className="w-5 h-5 text-slate-500" />
                Top Alumni Engagement
              </h2>
            </div>
            <div className="fc-job-list">
              {engagementScores.slice(0, 5).map((alum, idx) => (
                <div key={alum.profile_id || idx} className="fc-job-row">
                  <div className="fc-job-info">
                    <div className="fc-job-title">
                      #{idx + 1} {alum.full_name || alum.profile_id?.slice(0, 8) || 'Alumni'}
                    </div>
                    <div className="fc-job-meta">
                      Score: {alum.engagement_score ?? alum.score ?? '—'}
                      {alum.connections != null && ` · ${alum.connections} connections`}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </section>
        )}

        {/* Expired Jobs */}
        {expiredJobs && Array.isArray(expiredJobs) && expiredJobs.length > 0 && (
          <section className="v3-card">
            <div className="v3-card-header">
              <h2 style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <ClockIcon className="w-5 h-5 text-gray-400" />
                Expired Jobs ({expiredJobs.length})
              </h2>
            </div>
            <div className="fc-job-list">
              {expiredJobs.slice(0, 5).map((job) => (
                <div key={job.id} className="fc-job-row">
                  <div className="fc-job-info">
                    <div className="fc-job-title">{job.title || 'Untitled'}</div>
                    <div className="fc-job-meta">
                      Expired: {job.application_deadline ? new Date(job.application_deadline).toLocaleDateString() : 'Unknown'}
                    </div>
                  </div>
                  <span className="fc-status-pill fc-status-closed">Expired</span>
                </div>
              ))}
            </div>
          </section>
        )}

        {/* Cohort Tracking */}
        {cohortTracking && Array.isArray(cohortTracking) && cohortTracking.length > 0 && (
          <section className="v3-card">
            <div className="v3-card-header"><h2>Cohort Tracking</h2></div>
            <div style={{ overflowX: 'auto' }}>
              <table style={{ width: '100%', fontSize: '0.875rem', borderCollapse: 'collapse' }}>
                <thead>
                  <tr style={{ borderBottom: '2px solid #e5e7eb', textAlign: 'left' }}>
                    <th style={{ padding: '8px' }}>Cohort</th>
                    <th style={{ padding: '8px' }}>Dept</th>
                    <th style={{ padding: '8px' }}>Employed %</th>
                    <th style={{ padding: '8px' }}>Mentorship %</th>
                  </tr>
                </thead>
                <tbody>
                  {cohortTracking.slice(0, 8).map((row, idx) => (
                    <tr key={idx} style={{ borderBottom: '1px solid #f3f4f6' }}>
                      <td style={{ padding: '8px' }}>{row.graduation_year || row.cohort || '—'}</td>
                      <td style={{ padding: '8px' }}>{row.department || 'All'}</td>
                      <td style={{ padding: '8px' }}>{row.employment_rate != null ? `${Math.round(row.employment_rate)}%` : '—'}</td>
                      <td style={{ padding: '8px' }}>{row.mentorship_participation_rate != null ? `${Math.round(row.mentorship_participation_rate)}%` : '—'}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>
        )}
      </div>
    </div>
  );
}

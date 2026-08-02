import React, { useEffect, useState, useCallback } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useMentorshipSummary } from '../../hooks/useMentorshipSummary';
import { getDashboardSummaryForUser } from '../../api/dashboard';
import logger from '../../utils/logger';
import { Link } from 'react-router-dom';
import {
  UsersIcon,
  BriefcaseIcon,
  DocumentCheckIcon,
  ArrowPathIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
import './alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';
import TenantOwnerSetupBanner from './TenantOwnerSetupBanner';

export default function AdminDashboardV3() {
  const { user, profile } = useAuth();
  const userName = profile?.full_name || user?.email || 'Admin';

  const [summary, setSummary] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [lastUpdated, setLastUpdated] = useState(null);

  const { loading: mentorshipLoading, error: mentorshipError } = useMentorshipSummary();

  const fetchSummary = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setError(null);
    try {
      const rpcPromise = getDashboardSummaryForUser(user.id);
      const timeoutPromise = new Promise((_, reject) => setTimeout(() => reject(new Error('timeout')), 8000));
      const data = await Promise.race([rpcPromise, timeoutPromise]);
      setSummary(data || {});
      setLastUpdated(new Date());
    } catch (err) {
      logger.error('AdminDashboardV3 summary error:', err);
      setError(err);
    } finally {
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
      <header className="v3-dashboard-page-header">
        <h1>{`Welcome back, ${userName.split(' ')[0] || 'Admin'}`}</h1>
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
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#ef4444' }}>Data could not be retrieved</div>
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
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#ef4444' }}>Data could not be retrieved</div>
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
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#ef4444' }}>Data could not be retrieved</div>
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
              <ExclamationCircleIcon className="fc-empty-icon" style={{ color: '#f59e0b' }} />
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
      </div>
    </div>
  );
}

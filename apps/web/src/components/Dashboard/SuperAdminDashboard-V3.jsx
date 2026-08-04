import React, { useEffect, useState, useCallback } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { getDashboardSummaryForUser } from '../../api/dashboard';
import logger from '../../utils/logger';
import { Link } from 'react-router-dom';
import {
  UsersIcon,
  KeyIcon,
  ShieldCheckIcon,
  ArrowPathIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
import './alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';

export default function SuperAdminDashboardV3() {
  const { user, profile } = useAuth();
  const userName = profile?.full_name || user?.email || 'Platform Owner';

  const [summary, setSummary] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [lastUpdated, setLastUpdated] = useState(null);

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
      logger.error('SuperAdminDashboardV3 summary error:', err);
      setError(err);
      // No toast — the inline alert with retry button is the single error surface
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchSummary();
  }, [fetchSummary]);

  const counts = summary?.counts || {};
  const dataUnavailable = error && !loading;
  const timeStr = lastUpdated ? lastUpdated.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) : null;

  // Helper: show "Unavailable" when data failed, "—" when loading, real value otherwise
  const displayValue = (val, formatter = (v) => v) => {
    if (loading) return '—';
    if (dataUnavailable) return 'Unavailable';
    return formatter(val ?? 0);
  };

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{`Welcome back, ${userName.split(' ')[0] || 'Platform Owner'}`}</h1>
        <p>Platform-level access control and health.</p>
      </header>

      {/* Single error surface with retry button — no duplicate toast */}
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
        {/* Total Users — no decorative arrow, shows Unavailable on error */}
        <div className="v3-stat-card" data-testid="stat-card">
          <div className="v3-stat-icon teal"><UsersIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Total Users</div>
            <div className="v3-stat-value" data-testid="stat-value">
              {displayValue(counts.total_users ?? counts.total_alumni, (v) => v.toLocaleString())}
            </div>
            {timeStr && !dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#64748b' }}>
                Last updated {timeStr}
              </div>
            )}
            {dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#ef4444' }}>
                Data could not be retrieved
              </div>
            )}
          </div>
        </div>

        {/* Security Alerts — no decorative arrow, shows Unavailable on error */}
        <div className="v3-stat-card" data-testid="stat-card">
          <div className="v3-stat-icon purple"><ShieldCheckIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Security Alerts</div>
            <div className="v3-stat-value" data-testid="stat-value">
              {displayValue(counts.security_alerts)}
            </div>
            {timeStr && !dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#64748b' }}>
                Last updated {timeStr}
              </div>
            )}
            {dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#ef4444' }}>
                Data could not be retrieved
              </div>
            )}
          </div>
        </div>

        {/* Access Control — shows evidence (timestamp), not just "Live" */}
        <div className="v3-stat-card" data-testid="stat-card">
          <div className="v3-stat-icon amber"><KeyIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Access Control</div>
            <div className="v3-stat-value" data-testid="stat-value">
              {loading ? '—' : dataUnavailable ? 'Unavailable' : 'Live'}
            </div>
            {timeStr && !dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#64748b' }}>
                Last checked {timeStr}
              </div>
            )}
            {dataUnavailable && (
              <div className="v3-stat-change" style={{ fontSize: '0.75rem', color: '#ef4444' }}>
                Status could not be verified
              </div>
            )}
          </div>
        </div>
      </section>

      <div className="fc-dashboard-content">
        <section className="v3-card">
          <div className="v3-card-header"><h2>Platform Health</h2></div>
          {loading ? (
            <div className="fc-skeleton-list"><div className="fc-skeleton-row" /><div className="fc-skeleton-row" /></div>
          ) : dataUnavailable ? (
            /* Contradiction fix: don't say "All systems operational" when data failed */
            <div className="fc-empty-state">
              <ExclamationCircleIcon className="fc-empty-icon" style={{ color: '#64748b' }} />
              <div className="fc-empty-title">Partially available</div>
              <div className="fc-empty-text">
                Core access control is operational, but some dashboard statistics could not be loaded.
                <button
                  onClick={fetchSummary}
                  className="ml-2 text-sm font-medium underline hover:no-underline"
                  aria-label="Retry loading dashboard data"
                >
                  Retry
                </button>
              </div>
            </div>
          ) : (counts.security_alerts ?? 0) > 0 ? (
            <div className="fc-job-list">
              <Link to="/admin/activity-logs" className="fc-job-row fc-clickable-row">
                <div className="fc-job-info">
                  <div className="fc-job-title">{counts.security_alerts} active security alert{counts.security_alerts === 1 ? '' : 's'}</div>
                  <div className="fc-job-meta">Review and resolve security alerts</div>
                </div>
                <span className="fc-status-pill fc-status-error">Alert</span>
              </Link>
            </div>
          ) : (
            <div className="fc-empty-state">
              <ShieldCheckIcon className="fc-empty-icon" />
              <div className="fc-empty-title">All systems operational</div>
              <div className="fc-empty-text">
                No critical alerts right now.
                {timeStr && <span style={{ display: 'block', marginTop: '0.25rem', fontSize: '0.75rem', color: '#64748b' }}>Last checked {timeStr}</span>}
              </div>
            </div>
          )}
        </section>
      </div>
    </div>
  );
}

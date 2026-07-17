import React, { useEffect, useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import { Link } from 'react-router-dom';
import {
  UsersIcon,
  KeyIcon,
  ShieldCheckIcon,
  ArrowUpIcon,
  ArrowDownIcon,
  MinusIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
import './alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';

export default function SuperAdminDashboardV3() {
  const { user, profile } = useAuth();
  const userName = profile?.full_name || user?.email || 'Super Admin';

  const [summary, setSummary] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    let isMounted = true;
    async function fetchSummary() {
      if (!user?.id) return;
      setLoading(true);
      setError(null);
      try {
        const rpcPromise = supabase.rpc('get_dashboard_summary_for_user', { p_user_id: user.id });
        const timeoutPromise = new Promise((_, reject) => setTimeout(() => reject(new Error('timeout')), 8000));
        const { data, error } = await Promise.race([rpcPromise, timeoutPromise]);
        if (!isMounted) return;
        if (error) throw error;
        setSummary(data || {});
      } catch (err) {
        if (!isMounted) return;
        logger.error('SuperAdminDashboardV3 summary error:', err);
        setError(err);
        toast.error('Failed to load dashboard stats.');
      } finally {
        if (isMounted) setLoading(false);
      }
    }
    fetchSummary();
    return () => { isMounted = false; };
  }, [user?.id]);

  const counts = summary?.counts || {};

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{`Welcome back, ${userName.split(' ')[0] || 'Super Admin'}`}</h1>
        <p>Platform-level access control and health.</p>
      </header>
      {error && !loading && (
        <div className="fc-error-banner">
          <ExclamationCircleIcon className="fc-error-icon" />
          <span>Some dashboard data could not load. Please refresh.</span>
        </div>
      )}

      <section className="v3-stats-grid">
        <div className="v3-stat-card">
          <div className="v3-stat-icon teal"><UsersIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Total Users</div>
            <div className="v3-stat-value">{loading ? '—' : (counts.total_users ?? counts.total_alumni ?? 0).toLocaleString()}</div>
            <div className="v3-stat-change up"><ArrowUpIcon /> Platform</div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon purple"><ShieldCheckIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Security Alerts</div>
            <div className="v3-stat-value">{loading ? '—' : (counts.security_alerts ?? 0)}</div>
            <div className="v3-stat-change down"><ArrowDownIcon /> Monitor</div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon amber"><KeyIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Access Control</div>
            <div className="v3-stat-value">{loading ? '—' : 'Live'}</div>
            <div className="v3-stat-change neutral"><MinusIcon /> Active</div>
          </div>
        </div>
      </section>

      <div className="fc-dashboard-content">
        <section className="v3-card">
          <div className="v3-card-header"><h2>Platform Health</h2></div>
          {loading ? (
            <div className="fc-skeleton-list"><div className="fc-skeleton-row" /><div className="fc-skeleton-row" /></div>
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
              <div className="fc-empty-text">No critical alerts right now.</div>
            </div>
          )}
        </section>
      </div>
    </div>
  );
}

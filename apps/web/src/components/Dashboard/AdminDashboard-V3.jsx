import React, { useEffect, useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useMentorshipSummary } from '../../hooks/useMentorshipSummary';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import { Link } from 'react-router-dom';
import {
  UsersIcon,
  BriefcaseIcon,
  DocumentCheckIcon,
  ArrowUpIcon,
  ArrowDownIcon,
  MinusIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
import './alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';

export default function AdminDashboardV3() {
  const { user, profile } = useAuth();
  const userName = profile?.full_name || user?.email || 'Admin';

  const [summary, setSummary] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const { loading: mentorshipLoading, error: mentorshipError } = useMentorshipSummary();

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
        logger.error('AdminDashboardV3 summary error:', err);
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
  const isLoading = loading || mentorshipLoading;
  const hasError = error || mentorshipError;

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{`Welcome back, ${userName.split(' ')[0] || 'Admin'}`}</h1>
        <p>Administration overview and pending actions.</p>
      </header>
      {hasError && !isLoading && (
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
            <div className="v3-stat-value">{isLoading ? '—' : (counts.total_users ?? counts.total_alumni ?? 0).toLocaleString()}</div>
            <div className="v3-stat-change up"><ArrowUpIcon /> Platform</div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon purple"><DocumentCheckIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Pending Approvals</div>
            <div className="v3-stat-value">{isLoading ? '—' : (counts.pending_approvals ?? 0)}</div>
            <div className="v3-stat-change down"><ArrowDownIcon /> Need review</div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon amber"><BriefcaseIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Open Jobs</div>
            <div className="v3-stat-value">{isLoading ? '—' : (counts.active_jobs ?? 0)}</div>
            <div className="v3-stat-change neutral"><MinusIcon /> Active</div>
          </div>
        </div>
      </section>

      <div className="fc-dashboard-content">
        <section className="v3-card">
          <div className="v3-card-header"><h2>Admin Worklist</h2></div>
          {isLoading ? (
            <div className="fc-skeleton-list"><div className="fc-skeleton-row" /><div className="fc-skeleton-row" /></div>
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
              <div className="fc-empty-text">The worklist is clear. Check back for approvals.</div>
            </div>
          )}
        </section>
      </div>
    </div>
  );
}

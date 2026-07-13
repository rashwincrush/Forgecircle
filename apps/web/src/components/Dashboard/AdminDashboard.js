import React, { useState, useEffect } from 'react';
import { supabase } from '../../utils/supabase';
import { Link } from 'react-router-dom';
import {
  UsersIcon,
  CalendarIcon,
  BriefcaseIcon,
  CheckCircleIcon,
  ClockIcon,
  UserGroupIcon,
  XMarkIcon,
  ArrowTrendingUpIcon,
  ArrowTrendingDownIcon,
  MinusIcon
} from '@heroicons/react/24/outline';
import useRoleCounts from '../../hooks/useRoleCounts';
import NewsWidget from './NewsWidget';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import { ErrorBoundary } from '../shared/ErrorBoundary';
import { adminUsersUpdateProfileApproval } from '../../api/adminUsers';
import { toast } from 'react-hot-toast';
import HealthDashboard from '../Admin/HealthDashboard';
import DashboardPreferences from './DashboardPreferences';
import DOMPurify from 'dompurify';
import {
  AreaChart,
  Area,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ResponsiveContainer
} from 'recharts';
import { ConfirmationDialog } from '../shared/ConfirmationDialog';
import '../Auth/authV2.css';

function formatRelativeTime(dateString) {
  if (!dateString) return '';
  const date = new Date(dateString);
  const now = new Date();
  const seconds = Math.floor((now - date) / 1000);
  if (seconds < 60) return 'just now';
  const minutes = Math.floor(seconds / 60);
  if (minutes < 60) return `${minutes} min${minutes > 1 ? 's' : ''} ago`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `${hours} hour${hours > 1 ? 's' : ''} ago`;
  const days = Math.floor(hours / 24);
  if (days < 7) return `${days} day${days > 1 ? 's' : ''} ago`;
  const weeks = Math.floor(days / 7);
  return `${weeks} week${weeks > 1 ? 's' : ''} ago`;
}

const StatCard = ({ title, value, change, changeType, icon: Icon, color, loading }) => (
  <div
    className="dashboard-v2-stat-card"
    role="status"
    aria-label={`${title}: ${loading ? 'loading' : value}${change ? `, ${change}` : ''}`}
  >
    <div className="dashboard-v2-stat-card-top">
      <div className={`dashboard-v2-stat-icon ${color}`}>
        <Icon className="w-4 h-4" aria-hidden="true" />
      </div>
    </div>
    <p className="dashboard-v2-stat-value">
      {loading ? '…' : value}
    </p>
    <p className="dashboard-v2-stat-label">{title}</p>
    {change !== undefined && (
      <div className={`dashboard-v2-stat-change ${changeType}`}>
        {changeType === 'up' && <ArrowTrendingUpIcon className="w-3 h-3" aria-hidden="true" />}
        {changeType === 'down' && <ArrowTrendingDownIcon className="w-3 h-3" aria-hidden="true" />}
        {changeType === 'neutral' && <MinusIcon className="w-3 h-3" aria-hidden="true" />}
        <span>{change || '—'}</span>
      </div>
    )}
  </div>
);

const AdminDashboard = ({ user }) => {
  const { displayCounts, loading: countsLoading } = useRoleCounts();
  const newsEnabled = useFeatureFlag('news_enabled');
  const [metrics, setMetrics] = useState(null);
  const [metricsLoading, setMetricsLoading] = useState(true);
  const [pendingUsers, setPendingUsers] = useState([]);
  const [pendingUsersLoading, setPendingUsersLoading] = useState(true);
  const [pendingJobs, setPendingJobs] = useState([]);
  const [pendingEvents, setPendingEvents] = useState([]);
  const [pendingJobsTotal, setPendingJobsTotal] = useState(0);
  const [pendingEventsTotal, setPendingEventsTotal] = useState(0);
  const [pendingContentLoading, setPendingContentLoading] = useState(true);
  const [recentActivity, setRecentActivity] = useState([]);
  const [activityLoading, setActivityLoading] = useState(true);
  const [chartData, setChartData] = useState([]);
  const [chartLoading, setChartLoading] = useState(true);
  const [processingId, setProcessingId] = useState(null);
  const [rejectModal, setRejectModal] = useState({ open: false, profile: null, reason: '' });
  const [dashboardError, setDashboardError] = useState(false);
  const [visibleWidgets, setVisibleWidgets] = useState({
    stats: true, pendingUsers: true, chart: true,
    pendingJobs: true, pendingEvents: true, recentActivity: true, news: true,
  });

  useEffect(() => {
    fetchMetrics();
    fetchPendingUsers();
    fetchPendingContent();
    fetchRecentActivity();
    fetchChartData();
  }, []);

  const retryAll = () => {
    setDashboardError(false);
    fetchMetrics();
    fetchPendingUsers();
    fetchPendingContent();
    fetchRecentActivity();
    fetchChartData();
  };

  const fetchMetrics = async () => {
    try {
      setMetricsLoading(true);
      const { data, error } = await supabase.rpc('get_admin_dashboard_metrics');
      if (error) throw error;
      setMetrics(data);
    } catch (err) {
      // eslint-disable-next-line no-console
      console.warn('Metrics unavailable:', err?.message || err);
      toast.error('Failed to load dashboard metrics');
      setDashboardError(true);
    } finally {
      setMetricsLoading(false);
    }
  };

  const fetchPendingUsers = async () => {
    try {
      setPendingUsersLoading(true);
      const { data, error } = await supabase
        .from('profiles')
        .select('id, first_name, last_name, email, role, created_at, graduation_year, degree_program')
        .eq('approval_status', 'pending')
        .is('is_deleted', false)
        .order('created_at', { ascending: false })
        .limit(10);
      if (error) throw error;
      setPendingUsers(data || []);
    } catch (err) {
      // eslint-disable-next-line no-console
      console.warn('Pending users fetch failed:', err?.message || err);
      toast.error('Failed to load pending users');
      setDashboardError(true);
      setPendingUsers([]);
    } finally {
      setPendingUsersLoading(false);
    }
  };

  const fetchPendingContent = async () => {
    try {
      setPendingContentLoading(true);
      const [jobsRes, eventsRes, jobsCountRes, eventsCountRes] = await Promise.all([
        supabase.from('jobs').select('id, title, created_at').eq('approval_status', 'pending').order('created_at', { ascending: false }).limit(5),
        supabase.from('events').select('id, title, created_at').eq('approval_status', 'pending').order('created_at', { ascending: false }).limit(5),
        supabase.from('jobs').select('id', { count: 'exact', head: true }).eq('approval_status', 'pending'),
        supabase.from('events').select('id', { count: 'exact', head: true }).eq('approval_status', 'pending'),
      ]);
      setPendingJobs(jobsRes.data || []);
      setPendingEvents(eventsRes.data || []);
      setPendingJobsTotal(jobsCountRes.count || 0);
      setPendingEventsTotal(eventsCountRes.count || 0);
    } catch (err) {
      // eslint-disable-next-line no-console
      console.warn('Pending content fetch failed:', err?.message || err);
      toast.error('Failed to load pending content');
      setDashboardError(true);
      setPendingJobs([]);
      setPendingEvents([]);
      setPendingJobsTotal(0);
      setPendingEventsTotal(0);
    } finally {
      setPendingContentLoading(false);
    }
  };

  const fetchRecentActivity = async () => {
    try {
      setActivityLoading(true);
      const { data, error } = await supabase
        .from('admin_actions')
        .select('action_type, target_type, description, created_at, admin_id, profiles!admin_actions_admin_id_fkey(first_name, last_name, email)')
        .order('created_at', { ascending: false })
        .limit(10);
      if (error) throw error;
      const unique = [];
      const seen = new Set();
      (data || []).forEach(row => {
        const key = `${row.action_type}-${row.target_type}-${row.description}`;
        if (!seen.has(key)) {
          seen.add(key);
          const adminName = row.profiles
            ? `${row.profiles.first_name || ''} ${row.profiles.last_name || ''}`.trim() || row.profiles.email
            : 'Unknown Admin';
          unique.push({ ...row, admin_name: adminName });
        }
      });
      setRecentActivity(unique.slice(0, 5));
    } catch (err) {
      // eslint-disable-next-line no-console
      console.warn('Activity fetch failed:', err?.message || err);
      toast.error('Failed to load recent activity');
      setDashboardError(true);
      setRecentActivity([]);
    } finally {
      setActivityLoading(false);
    }
  };

  const fetchChartData = async () => {
    try {
      setChartLoading(true);
      const { data, error } = await supabase.rpc('get_admin_registration_chart', { p_days: 30 });
      if (error) throw error;
      setChartData(Array.isArray(data) ? data : []);
    } catch (err) {
      // eslint-disable-next-line no-console
      console.warn('Chart data fetch failed:', err?.message || err);
      toast.error('Failed to load registration chart');
      setDashboardError(true);
      setChartData([]);
    } finally {
      setChartLoading(false);
    }
  };

  const handleApproveUser = async (profile) => {
    setProcessingId(profile.id);
    try {
      await adminUsersUpdateProfileApproval({
        profileId: profile.id,
        decision: 'approve',
        notes: null,
      });
      toast.success(`${profile.first_name || profile.email} approved`);
      setPendingUsers(prev => prev.filter(u => u.id !== profile.id));
      fetchMetrics();
      fetchChartData();
    } catch (err) {
      toast.error(`Failed to approve: ${err.message || 'Unknown error'}`);
    } finally {
      setProcessingId(null);
    }
  };

  const handleRejectUser = (profile) => {
    setRejectModal({ open: true, profile, reason: '' });
  };

  const confirmRejectUser = async () => {
    const { profile, reason } = rejectModal;
    if (!profile) return;
    if (!reason || reason.trim().length < 10) {
      toast.error('Please provide a rejection reason of at least 10 characters.');
      return;
    }
    setProcessingId(profile.id);
    try {
      await adminUsersUpdateProfileApproval({
        profileId: profile.id,
        decision: 'reject',
        notes: reason.trim(),
      });
      toast.success(`${profile.first_name || profile.email} rejected`);
      setPendingUsers(prev => prev.filter(u => u.id !== profile.id));
      fetchMetrics();
    } catch (err) {
      toast.error(`Failed to reject: ${err.message || 'Unknown error'}`);
    } finally {
      setProcessingId(null);
      setRejectModal({ open: false, profile: null, reason: '' });
    }
  };

  const totalAlumniValue = countsLoading
    ? '…'
    : (displayCounts.alumni?.toLocaleString?.() || String(displayCounts.alumni ?? 0));

  // eslint-disable-next-line no-unused-vars
  const totalUsersValue = metricsLoading
    ? '…'
    : String((metrics?.total_alumni ?? 0) + (metrics?.pending_user_approvals ?? 0));

  const stats = [
    {
      title: 'Total Alumni',
      value: metricsLoading ? '…' : (metrics?.total_alumni ?? totalAlumniValue),
      change: metricsLoading ? '' : `${metrics?.new_alumni_this_week ?? 0} this week`,
      changeType: (metrics?.new_alumni_this_week || 0) > 0 ? 'up' : 'neutral',
      icon: UsersIcon,
      color: 'teal',
      loading: metricsLoading,
    },
    {
      title: 'Pending Users',
      value: metricsLoading ? '…' : (metrics?.pending_user_approvals ?? 0),
      change: 'Need review',
      changeType: (metrics?.pending_user_approvals || 0) > 0 ? 'up' : 'neutral',
      icon: ClockIcon,
      color: 'amber',
      loading: metricsLoading,
    },
    {
      title: 'Active Mentorships',
      value: metricsLoading ? '…' : (metrics?.active_mentorships ?? 0),
      change: '',
      changeType: 'neutral',
      icon: UserGroupIcon,
      color: 'green',
      loading: metricsLoading,
    },
    {
      title: 'Jobs This Month',
      value: metricsLoading ? '…' : (metrics?.jobs_posted_this_month ?? 0),
      change: `${metrics?.pending_job_approvals ?? 0} pending approval`,
      changeType: (metrics?.pending_job_approvals || 0) > 0 ? 'up' : 'neutral',
      icon: BriefcaseIcon,
      color: 'blue',
      loading: metricsLoading,
    },
  ];

  const getActionIcon = (type) => {
    if (type?.includes('profile') || type?.includes('user')) return <UsersIcon className="w-4 h-4" />;
    if (type?.includes('event')) return <CalendarIcon className="w-4 h-4" />;
    if (type?.includes('job')) return <BriefcaseIcon className="w-4 h-4" />;
    return <CheckCircleIcon className="w-4 h-4" />;
  };

  const getActionColor = (type) => {
    if (type?.includes('approve')) return 'dashboard-v2-activity-icon approve';
    if (type?.includes('delete') || type?.includes('reject')) return 'dashboard-v2-activity-icon reject';
    return 'dashboard-v2-activity-icon neutral';
  };

  return (
    <div className="dashboard-v2" role="main" aria-label="Admin dashboard">
      <a href="#dashboard-main" className="skip-link">Skip to main content</a>
      {/* Error banner — shown when any dashboard data failed to load */}
      {dashboardError && (
        <div
          className="dashboard-v2-card"
          role="alert"
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: '16px',
            padding: '12px 16px',
            marginBottom: '16px',
            border: '1px solid var(--fc-error)',
            backgroundColor: 'var(--fc-error-soft)',
            color: 'var(--fc-error-text)',
            fontSize: '14px',
          }}
        >
          <span>Some dashboard data failed to load.</span>
          <button
            type="button"
            onClick={retryAll}
            className="dashboard-v2-quick-btn"
            style={{ flexShrink: 0 }}
          >
            Retry
          </button>
        </div>
      )}

      {/* Page Header — lightweight, no card */}
      <div className="dashboard-v2-page-header">
        <div className="dashboard-v2-page-header-text">
          <h1 className="dashboard-v2-page-header-title">
            {(() => {
              const hour = new Date().getHours();
              if (hour < 12) return 'Good morning';
              if (hour < 17) return 'Good afternoon';
              return 'Good evening';
            })()}, {user?.user_metadata?.first_name || user?.email?.split('@')[0] || 'Admin'}
          </h1>
          <p className="dashboard-v2-page-header-subtitle">
            {new Date().toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' })} — manage users, approvals, and platform activity
          </p>
        </div>
        <DashboardPreferences
          triggerClassName="dashboard-v2-quick-btn"
          onChange={(widgets) => {
            const next = {};
            widgets.forEach(w => { next[w.id] = w.visible; });
            setVisibleWidgets(prev => ({ ...prev, ...next }));
          }}
        />
      </div>

      {/* Stat Cards */}
      {visibleWidgets.stats && (
        <div className="dashboard-v2-stat-grid" id="dashboard-main">
          {stats.map((stat, i) => (
            <StatCard key={i} {...stat} />
          ))}
        </div>
      )}

      {/* Action Queue */}
      <div className="dashboard-v2-section-label">Action Queue</div>
      <div className="dashboard-v2-grid">
        {visibleWidgets.pendingUsers && (
          <div className="dashboard-v2-card">
            <div className="dashboard-v2-card-header">
              <div>
                <h2 className="dashboard-v2-card-title">Pending User Approvals</h2>
                <p className="dashboard-v2-card-subtitle">Review and approve new registrations</p>
              </div>
              <Link
                to="/admin/users?status=pending"
                className="dashboard-v2-card-link"
              >
                View all →
              </Link>
            </div>

            {pendingUsersLoading ? (
              <div className="dashboard-v2-loading">Loading pending users…</div>
            ) : pendingUsers.length === 0 ? (
              <div className="dashboard-v2-empty">
                <CheckCircleIcon className="dashboard-v2-empty-icon" />
                <p className="dashboard-v2-empty-title">All caught up!</p>
                <p className="dashboard-v2-empty-text">No pending user approvals</p>
              </div>
            ) : (
              <div>
                {pendingUsers.map((profile) => {
                  const role = (profile.role || 'user').toLowerCase();
                  const avatarColor = role === 'employer' ? 'amber' : role === 'student' ? 'blue' : role === 'placement_officer' || role === 'admin' ? 'purple' : 'teal';
                  return (
                    <div key={profile.id} className="dashboard-v2-list-item">
                      <div className={`dashboard-v2-avatar av-${avatarColor}`}>
                        {(profile.first_name?.[0] || profile.email?.[0] || '?').toUpperCase()}
                      </div>
                      <div className="flex-1 min-w-0">
                        <p className="dashboard-v2-item-title truncate">
                          {profile.first_name || ''} {profile.last_name || ''}
                          {!profile.first_name && !profile.last_name && profile.email}
                        </p>
                        <p className="dashboard-v2-item-subtitle truncate">{profile.email}</p>
                        <div className="dashboard-v2-item-meta">
                          <span className="dashboard-v2-tag">
                            {profile.role || 'user'}
                          </span>
                          {profile.graduation_year && (
                            <span className="dashboard-v2-item-subtitle">
                              Batch {profile.graduation_year}
                            </span>
                          )}
                          <span className="dashboard-v2-item-subtitle">
                            {formatRelativeTime(profile.created_at)}
                          </span>
                        </div>
                      </div>
                      <div className="flex items-center gap-2 flex-shrink-0">
                        <button
                          onClick={() => handleApproveUser(profile)}
                          disabled={processingId === profile.id}
                          className="dashboard-v2-btn-approve"
                        >
                          {processingId === profile.id ? (
                            <ClockIcon className="w-4 h-4 animate-spin" />
                          ) : (
                            <CheckCircleIcon className="w-4 h-4" />
                          )}
                          {processingId === profile.id ? '…' : 'Approve'}
                        </button>
                        <button
                          onClick={() => handleRejectUser(profile)}
                          disabled={processingId === profile.id}
                          className="dashboard-v2-btn-reject"
                        >
                          <XMarkIcon className="w-4 h-4" />
                          Reject
                        </button>
                      </div>
                    </div>
                  );
                })}
              </div>
            )}
          </div>
        )}

        {visibleWidgets.pendingJobs && (
          <div className="dashboard-v2-card">
            <div className="dashboard-v2-card-header">
              <div>
                <h3 className="dashboard-v2-card-title">Latest Pending Jobs</h3>
                {!pendingContentLoading && pendingJobsTotal > 0 && (
                  <p className="dashboard-v2-card-subtitle">
                    Showing {Math.min(pendingJobs.length, 5)} of {pendingJobsTotal} pending
                  </p>
                )}
              </div>
              <Link
                to="/admin/settings?tab=content&type=jobs&status=pending"
                className="dashboard-v2-card-link"
              >
                Moderate →
              </Link>
            </div>
            {pendingContentLoading ? (
              <div className="dashboard-v2-loading">Loading…</div>
            ) : pendingJobs.length === 0 ? (
              <div className="dashboard-v2-loading">No pending jobs</div>
            ) : (
              <div>
                {pendingJobs.map(job => (
                  <Link
                    key={job.id}
                    to="/admin/settings?tab=content&type=jobs&status=pending"
                    className="dashboard-v2-list-item"
                  >
                    <p className="dashboard-v2-item-title truncate">{job.title}</p>
                    <p className="dashboard-v2-item-subtitle">{formatRelativeTime(job.created_at)}</p>
                  </Link>
                ))}
              </div>
            )}
          </div>
        )}

        {visibleWidgets.pendingEvents && (
          <div className="dashboard-v2-card">
            <div className="dashboard-v2-card-header">
              <div>
                <h3 className="dashboard-v2-card-title">Latest Pending Events</h3>
                {!pendingContentLoading && pendingEventsTotal > 0 && (
                  <p className="dashboard-v2-card-subtitle">
                    Showing {Math.min(pendingEvents.length, 5)} of {pendingEventsTotal} pending
                  </p>
                )}
              </div>
              <Link
                to="/admin/events/moderation"
                className="dashboard-v2-card-link"
              >
                Moderate →
              </Link>
            </div>
            {pendingContentLoading ? (
              <div className="dashboard-v2-loading">Loading…</div>
            ) : pendingEvents.length === 0 ? (
              <div className="dashboard-v2-loading">No pending events</div>
            ) : (
              <div>
                {pendingEvents.map(event => (
                  <Link
                    key={event.id}
                    to="/admin/events/moderation"
                    className="dashboard-v2-list-item"
                  >
                    <p className="dashboard-v2-item-title truncate">{event.title}</p>
                    <p className="dashboard-v2-item-subtitle">{formatRelativeTime(event.created_at)}</p>
                  </Link>
                ))}
              </div>
            )}
          </div>
        )}

        <HealthDashboard />
      </div>

      {/* Insights */}
      <div className="dashboard-v2-section-label">Insights</div>
      <div className="dashboard-v2-grid">
        {visibleWidgets.chart && (
          <div className="dashboard-v2-card" style={{ padding: '16px' }}>
            <div className="flex flex-col sm:flex-row items-center justify-between mb-6">
              <div>
                <h2 className="dashboard-v2-card-title">New Registrations</h2>
                <p className="dashboard-v2-card-subtitle">Last 30 days</p>
              </div>
              <div className="dashboard-v2-chart-legend">
                <span className="dashboard-v2-chart-legend-dot" />
                Users
              </div>
            </div>
            {chartLoading ? (
              <div className="dashboard-v2-loading" style={{ height: '180px', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>Loading chart…</div>
            ) : chartData.length === 0 ? (
              <div className="dashboard-v2-loading" style={{ height: '180px', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>No data</div>
            ) : (
              <ResponsiveContainer width="100%" height={180}>
                <AreaChart data={chartData} margin={{ top: 5, right: 5, left: -20, bottom: 0 }}>
                  <defs>
                    <linearGradient id="colorCount" x1="0" y1="0" x2="0" y2="1">
                      <stop offset="5%" stopColor="var(--fc-primary)" stopOpacity={0.2} />
                      <stop offset="95%" stopColor="var(--fc-primary)" stopOpacity={0} />
                    </linearGradient>
                  </defs>
                  <CartesianGrid strokeDasharray="3 3" stroke="var(--fc-border-soft)" />
                  <XAxis
                    dataKey="date"
                    tick={{ fontSize: 11, fill: 'var(--fc-text-muted)' }}
                    tickLine={false}
                    axisLine={{ stroke: 'var(--fc-border)' }}
                    interval={4}
                  />
                  <YAxis
                    tick={{ fontSize: 11, fill: 'var(--fc-text-muted)' }}
                    tickLine={false}
                    axisLine={false}
                    allowDecimals={false}
                  />
                  <Tooltip
                    contentStyle={{
                      backgroundColor: 'var(--fc-surface)',
                      border: '1px solid var(--fc-border)',
                      borderRadius: '8px',
                      fontSize: '13px',
                      boxShadow: '0 4px 6px -1px rgba(0,0,0,0.1)',
                    }}
                  />
                  <Area
                    type="monotone"
                    dataKey="count"
                    stroke="var(--fc-primary)"
                    strokeWidth={2}
                    fillOpacity={1}
                    fill="url(#colorCount)"
                  />
                </AreaChart>
              </ResponsiveContainer>
            )}
          </div>
        )}

        {visibleWidgets.recentActivity && (
          <div className="dashboard-v2-card">
            <div className="dashboard-v2-card-header">
              <h3 className="dashboard-v2-card-title">Recent Activity</h3>
              <Link
                to="/admin/activity-logs"
                className="dashboard-v2-card-link"
              >
                View all →
              </Link>
            </div>
            {activityLoading ? (
              <div className="dashboard-v2-loading">Loading…</div>
            ) : recentActivity.length === 0 ? (
              <div className="dashboard-v2-loading">No recent activity</div>
            ) : (
              <div>
                {recentActivity.map((row, i) => (
                  <div key={i} className="dashboard-v2-list-item">
                    <div className={getActionColor(row.action_type)}>
                      {getActionIcon(row.action_type)}
                    </div>
                    <div className="flex-1 min-w-0">
                      <p className="dashboard-v2-item-title capitalize">
                        {row.action_type?.replace(/_/g, ' ')}
                        {row.target_type && <span style={{ color: 'var(--fc-text-body)' }}> {row.target_type}</span>}
                      </p>
                      {row.description && (
                        <p className="dashboard-v2-item-subtitle truncate">
                          {DOMPurify.sanitize(row.description, { ALLOWED_TAGS: [], ALLOWED_ATTR: [] })}
                        </p>
                      )}
                      <p className="dashboard-v2-item-subtitle">
                        {row.admin_name && row.admin_name !== 'Unknown Admin' && (
                          <span style={{ color: 'var(--fc-text-body)' }}>by {row.admin_name} · </span>
                        )}
                        {formatRelativeTime(row.created_at)}
                      </p>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}
      </div>

      {/* Latest Announcements — only when feature flag is enabled */}
      {newsEnabled && visibleWidgets.news && (
        <ErrorBoundary fallback={<div className="dashboard-v2-card" style={{ padding: '24px', marginBottom: '24px', fontSize: '14px', color: 'var(--fc-text-body)' }}>Announcements unavailable</div>}>
          <NewsWidget />
        </ErrorBoundary>
      )}


      {/* Rejection Modal */}
      <ConfirmationDialog
        isOpen={rejectModal.open}
        onClose={() => setRejectModal({ open: false, profile: null, reason: '' })}
        onConfirm={confirmRejectUser}
        title="Reject User"
        description={`Reject ${rejectModal.profile?.first_name || rejectModal.profile?.email || 'this user'}? They will be notified of the rejection.`}
        confirmText="Reject User"
        variant="danger"
        loading={processingId === rejectModal.profile?.id}
        itemName={rejectModal.profile?.first_name || rejectModal.profile?.email}
      >
        <label className="block text-sm font-medium text-gray-700 mb-1">
          Reason (required, min 10 characters)
        </label>
        <textarea
          value={rejectModal.reason}
          onChange={(e) => setRejectModal(prev => ({ ...prev, reason: e.target.value }))}
          placeholder="e.g. Incomplete profile information — please add your graduation year and degree"
          rows={3}
          minLength={10}
          className={`w-full rounded-lg border px-3 py-2 text-sm focus:ring-1 outline-none ${
            rejectModal.reason && rejectModal.reason.trim().length > 0 && rejectModal.reason.trim().length < 10
              ? 'border-red-400 focus:border-red-500 focus:ring-red-500'
              : 'border-gray-300 focus:border-teal-500 focus:ring-teal-500'
          }`}
          aria-label="Reason for rejection"
        />
        {rejectModal.reason && rejectModal.reason.trim().length > 0 && rejectModal.reason.trim().length < 10 && (
          <p className="mt-1 text-xs text-red-600">
            {rejectModal.reason.trim().length}/10 characters — please provide more detail
          </p>
        )}
      </ConfirmationDialog>
    </div>
  );
};

export default AdminDashboard;

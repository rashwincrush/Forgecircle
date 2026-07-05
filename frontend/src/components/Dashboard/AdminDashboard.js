import React, { useState, useEffect } from 'react';
import { supabase } from '../../utils/supabase';
import { Link } from 'react-router-dom';
import {
  UsersIcon,
  CalendarIcon,
  BriefcaseIcon,
  CheckCircleIcon,
  ClockIcon,
  RocketLaunchIcon,
  UserGroupIcon,
  XMarkIcon,
  ArrowTrendingUpIcon,
  ArrowTrendingDownIcon,
  MinusIcon,
  DocumentCheckIcon,
  BuildingOffice2Icon
} from '@heroicons/react/24/outline';
import useRoleCounts from '../../hooks/useRoleCounts';
import AdminNarrativeCard from '../Admin/AdminNarrativeCard';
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
    className="bg-white rounded-xl p-6 shadow-sm border border-gray-100 hover:shadow-md transition-shadow"
    role="status"
    aria-label={`${title}: ${loading ? 'loading' : value}${change ? `, ${change}` : ''}`}
  >
    <div className="flex items-center justify-between">
      <div className="flex-1">
        <p className="text-sm font-medium text-gray-500">{title}</p>
        <p className="text-3xl font-bold text-gray-900 mt-1">
          {loading ? '…' : value}
        </p>
        {change !== undefined && (
          <div className="flex items-center mt-2">
            {changeType === 'up' && <ArrowTrendingUpIcon className="w-4 h-4 text-green-500 mr-1" aria-hidden="true" />}
            {changeType === 'down' && <ArrowTrendingDownIcon className="w-4 h-4 text-red-500 mr-1" aria-hidden="true" />}
            {changeType === 'neutral' && <MinusIcon className="w-4 h-4 text-gray-400 mr-1" aria-hidden="true" />}
            <span className={`text-sm font-medium ${
              changeType === 'up' ? 'text-green-600' :
              changeType === 'down' ? 'text-red-600' : 'text-gray-500'
            }`}>
              {change}
            </span>
          </div>
        )}
      </div>
      <div className={`p-3 rounded-xl ${color}`}>
        <Icon className="w-6 h-6 text-white" aria-hidden="true" />
      </div>
    </div>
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

  const fetchMetrics = async () => {
    try {
      setMetricsLoading(true);
      const { data, error } = await supabase.rpc('get_admin_dashboard_metrics');
      if (error) throw error;
      setMetrics(data);
    } catch (err) {
      // eslint-disable-next-line no-console
      console.warn('Metrics unavailable:', err?.message || err);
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
        .select('action_type, target_type, description, created_at')
        .order('created_at', { ascending: false })
        .limit(5);
      if (error) throw error;
      const unique = [];
      const seen = new Set();
      (data || []).forEach(row => {
        const key = `${row.action_type}-${row.target_type}-${row.description}`;
        if (!seen.has(key)) {
          seen.add(key);
          unique.push(row);
        }
      });
      setRecentActivity(unique.slice(0, 5));
    } catch (err) {
      // eslint-disable-next-line no-console
      console.warn('Activity fetch failed:', err?.message || err);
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
    setProcessingId(profile.id);
    try {
      await adminUsersUpdateProfileApproval({
        profileId: profile.id,
        decision: 'reject',
        notes: reason || null,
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
      color: 'bg-blue-500',
      loading: metricsLoading,
    },
    {
      title: 'Pending Users',
      value: metricsLoading ? '…' : (metrics?.pending_user_approvals ?? 0),
      change: 'Need review',
      changeType: (metrics?.pending_user_approvals || 0) > 0 ? 'up' : 'neutral',
      icon: ClockIcon,
      color: 'bg-amber-500',
      loading: metricsLoading,
    },
    {
      title: 'Active Mentorships',
      value: metricsLoading ? '…' : (metrics?.active_mentorships ?? 0),
      change: '',
      changeType: 'neutral',
      icon: UserGroupIcon,
      color: 'bg-green-500',
      loading: metricsLoading,
    },
    {
      title: 'Jobs This Month',
      value: metricsLoading ? '…' : (metrics?.jobs_posted_this_month ?? 0),
      change: `${metrics?.pending_job_approvals ?? 0} pending approval`,
      changeType: (metrics?.pending_job_approvals || 0) > 0 ? 'up' : 'neutral',
      icon: BriefcaseIcon,
      color: 'bg-purple-500',
      loading: metricsLoading,
    },
  ];

  const placementsEnabled = useFeatureFlag('placements_enabled');

  const quickActions = [
    { title: 'User Management', icon: UsersIcon, link: '/admin/users', color: 'bg-blue-500' },
    { title: 'Content Moderation', icon: DocumentCheckIcon, link: '/admin/settings?tab=content', color: 'bg-amber-500' },
    ...(placementsEnabled
      ? [
          { title: 'Companies', icon: BuildingOffice2Icon, link: '/admin/companies', color: 'bg-emerald-500' },
          { title: 'Placement Drives', icon: RocketLaunchIcon, link: '/admin/placement-drives', color: 'bg-purple-500' },
        ]
      : []),
  ];

  const getActionIcon = (type) => {
    if (type?.includes('profile') || type?.includes('user')) return <UsersIcon className="w-4 h-4" />;
    if (type?.includes('event')) return <CalendarIcon className="w-4 h-4" />;
    if (type?.includes('job')) return <BriefcaseIcon className="w-4 h-4" />;
    return <CheckCircleIcon className="w-4 h-4" />;
  };

  const getActionColor = (type) => {
    if (type?.includes('approve')) return 'bg-green-100 text-green-700';
    if (type?.includes('delete') || type?.includes('reject')) return 'bg-red-100 text-red-700';
    return 'bg-gray-100 text-gray-700';
  };

  return (
    <div className="space-y-6 max-w-7xl mx-auto">
      {/* Welcome Header */}
      <div className="bg-gradient-to-r from-ocean-600 to-blue-700 rounded-xl p-6 text-white shadow-lg">
        <div className="flex items-center justify-between">
          <div>
            <div className="flex items-center gap-3">
              <RocketLaunchIcon className="w-8 h-8 text-white" />
              <h1 className="text-2xl font-bold">Admin Dashboard</h1>
            </div>
            <p className="mt-2 text-white/90">Manage users, approvals, and platform activity</p>
          </div>
          <div className="hidden md:flex gap-3">
            {quickActions.map((action, i) => {
              const Icon = action.icon;
              return (
                <Link
                  key={i}
                  to={action.link}
                  aria-label={action.title}
                  className="flex items-center gap-2 px-4 py-2 bg-white/15 hover:bg-white/25 rounded-lg text-sm font-medium backdrop-blur-sm transition-colors"
                >
                  <Icon className="w-4 h-4" />
                  {action.title}
                </Link>
              );
            })}
            <DashboardPreferences
              triggerClassName="flex items-center gap-2 px-4 py-2 bg-white/15 hover:bg-white/25 rounded-lg text-sm font-medium backdrop-blur-sm transition-colors text-white"
              onChange={(widgets) => {
                const next = {};
                widgets.forEach(w => { next[w.id] = w.visible; });
                setVisibleWidgets(prev => ({ ...prev, ...next }));
              }}
            />
          </div>
        </div>
      </div>

      <AdminNarrativeCard />

      {/* Latest Announcements — only when feature flag is enabled */}
      {newsEnabled && visibleWidgets.news && (
        <ErrorBoundary fallback={<div className="bg-white rounded-2xl border border-gray-100 p-6 mb-6 shadow-sm text-sm text-gray-500">Announcements unavailable</div>}>
          <NewsWidget />
        </ErrorBoundary>
      )}

      {/* Stat Cards */}
      {visibleWidgets.stats && (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          {stats.map((stat, i) => (
            <StatCard key={i} {...stat} />
          ))}
        </div>
      )}

      {/* Main Content: Pending Users + Chart */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Pending User Approvals — takes 2/3 */}
        <div className="lg:col-span-2 space-y-6">
          {visibleWidgets.pendingUsers && (
          <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden">
            <div className="px-6 py-4 border-b border-gray-100 flex items-center justify-between">
              <div>
                <h2 className="text-lg font-semibold text-gray-900">Pending User Approvals</h2>
                <p className="text-sm text-gray-500">Review and approve new registrations</p>
              </div>
              <Link
                to="/admin/users?status=pending"
                className="text-sm font-medium text-ocean-600 hover:text-ocean-700"
              >
                View all →
              </Link>
            </div>

            {pendingUsersLoading ? (
              <div className="p-8 text-center text-gray-500">Loading pending users…</div>
            ) : pendingUsers.length === 0 ? (
              <div className="p-8 text-center">
                <CheckCircleIcon className="w-12 h-12 text-green-400 mx-auto mb-3" />
                <p className="text-gray-900 font-medium">All caught up!</p>
                <p className="text-sm text-gray-500 mt-1">No pending user approvals</p>
              </div>
            ) : (
              <div className="divide-y divide-gray-100">
                {pendingUsers.map((profile) => (
                  <div key={profile.id} className="px-6 py-4 flex items-center hover:bg-gray-50 transition-colors">
                    <div className="w-10 h-10 rounded-full bg-gray-100 flex items-center justify-center flex-shrink-0">
                      <span className="text-sm font-semibold text-gray-600">
                        {(profile.first_name?.[0] || profile.email?.[0] || '?').toUpperCase()}
                      </span>
                    </div>
                    <div className="ml-4 flex-1 min-w-0">
                      <p className="text-sm font-medium text-gray-900 truncate">
                        {profile.first_name || ''} {profile.last_name || ''}
                        {!profile.first_name && !profile.last_name && profile.email}
                      </p>
                      <p className="text-xs text-gray-500 truncate">{profile.email}</p>
                      <div className="flex items-center gap-2 mt-1">
                        <span className="inline-flex items-center px-2 py-0.5 rounded text-xs font-medium bg-gray-100 text-gray-700 capitalize">
                          {profile.role || 'user'}
                        </span>
                        {profile.graduation_year && (
                          <span className="text-xs text-gray-400">
                            Batch {profile.graduation_year}
                          </span>
                        )}
                        <span className="text-xs text-gray-400">
                          {formatRelativeTime(profile.created_at)}
                        </span>
                      </div>
                    </div>
                    <div className="flex items-center gap-2 ml-4 flex-shrink-0">
                      <button
                        onClick={() => handleApproveUser(profile)}
                        disabled={processingId === profile.id}
                        className="inline-flex items-center px-3 py-1.5 bg-green-50 text-green-700 rounded-lg text-sm font-medium hover:bg-green-100 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
                      >
                        {processingId === profile.id ? (
                          <ClockIcon className="w-4 h-4 animate-spin" />
                        ) : (
                          <CheckCircleIcon className="w-4 h-4 mr-1" />
                        )}
                        {processingId === profile.id ? '…' : 'Approve'}
                      </button>
                      <button
                        onClick={() => handleRejectUser(profile)}
                        disabled={processingId === profile.id}
                        className="inline-flex items-center px-3 py-1.5 bg-red-50 text-red-700 rounded-lg text-sm font-medium hover:bg-red-100 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
                      >
                        <XMarkIcon className="w-4 h-4 mr-1" />
                        Reject
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
          )}

          {/* Registration Trend Chart */}
          {visibleWidgets.chart && (
          <div className="bg-white rounded-xl shadow-sm border border-gray-100 p-6">
            <div className="flex items-center justify-between mb-6">
              <div>
                <h2 className="text-lg font-semibold text-gray-900">New Registrations</h2>
                <p className="text-sm text-gray-500">Last 30 days</p>
              </div>
              <div className="flex items-center gap-2 text-sm text-gray-500">
                <span className="w-3 h-3 rounded-full bg-ocean-400" />
                Users
              </div>
            </div>
            {chartLoading ? (
              <div className="h-64 flex items-center justify-center text-gray-400">Loading chart…</div>
            ) : chartData.length === 0 ? (
              <div className="h-64 flex items-center justify-center text-gray-400">No data</div>
            ) : (
              <ResponsiveContainer width="100%" height={240}>
                <AreaChart data={chartData} margin={{ top: 5, right: 5, left: -20, bottom: 0 }}>
                  <defs>
                    <linearGradient id="colorCount" x1="0" y1="0" x2="0" y2="1">
                      <stop offset="5%" stopColor="#0ea5e9" stopOpacity={0.2} />
                      <stop offset="95%" stopColor="#0ea5e9" stopOpacity={0} />
                    </linearGradient>
                  </defs>
                  <CartesianGrid strokeDasharray="3 3" stroke="#f1f5f9" />
                  <XAxis
                    dataKey="date"
                    tick={{ fontSize: 11, fill: '#94a3b8' }}
                    tickLine={false}
                    axisLine={{ stroke: '#e2e8f0' }}
                    interval={4}
                  />
                  <YAxis
                    tick={{ fontSize: 11, fill: '#94a3b8' }}
                    tickLine={false}
                    axisLine={false}
                    allowDecimals={false}
                  />
                  <Tooltip
                    contentStyle={{
                      backgroundColor: '#fff',
                      border: '1px solid #e2e8f0',
                      borderRadius: '8px',
                      fontSize: '13px',
                      boxShadow: '0 4px 6px -1px rgba(0,0,0,0.1)',
                    }}
                  />
                  <Area
                    type="monotone"
                    dataKey="count"
                    stroke="#0ea5e9"
                    strokeWidth={2}
                    fillOpacity={1}
                    fill="url(#colorCount)"
                  />
                </AreaChart>
              </ResponsiveContainer>
            )}
          </div>
          )}
        </div>

        {/* Right Sidebar — takes 1/3 */}
        <div className="space-y-6">
          {/* System Health — Enterprise observability */}
          <HealthDashboard />

          {/* Pending Jobs */}
          {visibleWidgets.pendingJobs && (
          <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden">
            <div className="px-5 py-4 border-b border-gray-100 flex items-center justify-between">
              <div>
                <h3 className="font-semibold text-gray-900">Latest Pending Jobs</h3>
                {!pendingContentLoading && pendingJobsTotal > 0 && (
                  <p className="text-xs text-gray-500 mt-0.5">
                    Showing {Math.min(pendingJobs.length, 5)} of {pendingJobsTotal} pending
                  </p>
                )}
              </div>
              <Link
                to="/admin/settings?tab=content&type=jobs&status=pending"
                className="text-xs font-medium text-ocean-600 hover:text-ocean-700"
              >
                Moderate →
              </Link>
            </div>
            {pendingContentLoading ? (
              <div className="p-5 text-sm text-gray-400">Loading…</div>
            ) : pendingJobs.length === 0 ? (
              <div className="p-5 text-sm text-gray-400">No pending jobs</div>
            ) : (
              <div className="divide-y divide-gray-50">
                {pendingJobs.map(job => (
                  <Link
                    key={job.id}
                    to="/admin/settings?tab=content&type=jobs&status=pending"
                    className="block px-5 py-3 hover:bg-gray-50 transition-colors"
                  >
                    <p className="text-sm font-medium text-gray-900 truncate">{job.title}</p>
                    <p className="text-xs text-gray-400 mt-0.5">{formatRelativeTime(job.created_at)}</p>
                  </Link>
                ))}
              </div>
            )}
          </div>
          )}

          {/* Pending Events */}
          {visibleWidgets.pendingEvents && (
          <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden">
            <div className="px-5 py-4 border-b border-gray-100 flex items-center justify-between">
              <div>
                <h3 className="font-semibold text-gray-900">Latest Pending Events</h3>
                {!pendingContentLoading && pendingEventsTotal > 0 && (
                  <p className="text-xs text-gray-500 mt-0.5">
                    Showing {Math.min(pendingEvents.length, 5)} of {pendingEventsTotal} pending
                  </p>
                )}
              </div>
              <Link
                to="/admin/events/moderation"
                className="text-xs font-medium text-ocean-600 hover:text-ocean-700"
              >
                Moderate →
              </Link>
            </div>
            {pendingContentLoading ? (
              <div className="p-5 text-sm text-gray-400">Loading…</div>
            ) : pendingEvents.length === 0 ? (
              <div className="p-5 text-sm text-gray-400">No pending events</div>
            ) : (
              <div className="divide-y divide-gray-50">
                {pendingEvents.map(event => (
                  <Link
                    key={event.id}
                    to="/admin/events/moderation"
                    className="block px-5 py-3 hover:bg-gray-50 transition-colors"
                  >
                    <p className="text-sm font-medium text-gray-900 truncate">{event.title}</p>
                    <p className="text-xs text-gray-400 mt-0.5">{formatRelativeTime(event.created_at)}</p>
                  </Link>
                ))}
              </div>
            )}
          </div>
          )}

          {/* Recent Activity */}
          {visibleWidgets.recentActivity && (
          <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden">
            <div className="px-5 py-4 border-b border-gray-100 flex items-center justify-between">
              <h3 className="font-semibold text-gray-900">Recent Activity</h3>
              <Link
                to="/admin/activity-logs"
                className="text-xs font-medium text-ocean-600 hover:text-ocean-700"
              >
                View all →
              </Link>
            </div>
            {activityLoading ? (
              <div className="p-5 text-sm text-gray-400">Loading…</div>
            ) : recentActivity.length === 0 ? (
              <div className="p-5 text-sm text-gray-400">No recent activity</div>
            ) : (
              <div className="divide-y divide-gray-50">
                {recentActivity.map((row, i) => (
                  <div key={i} className="px-5 py-3 flex items-start gap-3 hover:bg-gray-50 transition-colors">
                    <div className={`mt-0.5 w-8 h-8 rounded-lg flex items-center justify-center flex-shrink-0 ${getActionColor(row.action_type)}`}>
                      {getActionIcon(row.action_type)}
                    </div>
                    <div className="flex-1 min-w-0">
                      <p className="text-sm text-gray-800 capitalize">
                        {row.action_type?.replace(/_/g, ' ')}
                        {row.target_type && <span className="text-gray-500"> {row.target_type}</span>}
                      </p>
                      {row.description && (
                        <p className="text-xs text-gray-400 mt-0.5 truncate">
                          {DOMPurify.sanitize(row.description, { ALLOWED_TAGS: [], ALLOWED_ATTR: [] })}
                        </p>
                      )}
                      <p className="text-xs text-gray-400 mt-0.5">{formatRelativeTime(row.created_at)}</p>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
          )}
        </div>
      </div>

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
          Reason (optional)
        </label>
        <textarea
          value={rejectModal.reason}
          onChange={(e) => setRejectModal(prev => ({ ...prev, reason: e.target.value }))}
          placeholder="e.g. Incomplete profile information"
          rows={3}
          className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
          aria-label="Reason for rejection"
        />
      </ConfirmationDialog>
    </div>
  );
};

export default AdminDashboard;

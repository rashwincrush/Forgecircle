import React, { useState, useEffect, useCallback, useMemo } from 'react';
import {
  ChartBarIcon,
  UsersIcon,
  CalendarIcon,
  BriefcaseIcon,
  AcademicCapIcon,
  UserGroupIcon,
  ChatBubbleLeftRightIcon,
  ArrowTrendingUpIcon,
  ArrowTrendingDownIcon,
  EyeIcon,
  BellIcon,
  NewspaperIcon
} from '@heroicons/react/24/outline';
import { adminRpc, adminTableCount } from '../../api/admin';
import { downloadCSV } from '../../utils/csv';
import logger from '../../utils/logger';
import { useAnalytics } from '../../hooks/useAnalytics';
import useDataActionGuard from '../../hooks/useDataActionGuard';
import { usePermissions } from '../../hooks/usePermissions';

const Analytics = () => {
  const { canExport, blockReason } = useDataActionGuard();
  const [selectedPeriod, setSelectedPeriod] = useState('30d');
  const [selectedTab, setSelectedTab] = useState('overview');
  const [alumniCount, setAlumniCount] = useState(null);
  const [alumniCountLoading, setAlumniCountLoading] = useState(true);
  // Live analytics from RPCs
  const [overviewRpc, setOverviewRpc] = useState(null);
  const [recentRpc, setRecentRpc] = useState([]);
  // Real analytics data from custom hook
  const {
    metrics,
    loading: analyticsLoading,
    error: analyticsError,
    refetch: refetchAnalytics,
    activeUsers,
    jobsPosted,
    applications30d,
    eventsPublished,
    groupsPublic,
    mentorshipsActive,
    userApprovalsPending
  } = useAnalytics();

  // Real analytics data from database
  // P2 fix: Wrap in useMemo to avoid recompute on every render
  const overviewStats = useMemo(() => [
    {
      title: 'Total Alumni',
      value: '—',
      change: '',
      trend: '',
      icon: UsersIcon,
      color: 'text-blue-600',
      bgColor: 'bg-blue-100'
    },
    {
      title: 'Active Users',
      value: analyticsLoading ? '—' : (activeUsers ?? 0).toLocaleString(),
      change: '',
      trend: '',
      icon: EyeIcon,
      color: 'text-green-600',
      bgColor: 'bg-green-100'
    },
    {
      title: 'Events Published',
      value: analyticsLoading ? '—' : (eventsPublished ?? 0).toLocaleString(),
      change: '',
      trend: '',
      icon: CalendarIcon,
      color: 'text-purple-600',
      bgColor: 'bg-purple-100'
    },
    {
      title: 'Job Postings',
      value: analyticsLoading ? '—' : (jobsPosted ?? 0).toLocaleString(),
      change: '',
      trend: '',
      icon: BriefcaseIcon,
      color: 'text-slate-600',
      bgColor: 'bg-slate-100'
    }
  ], [analyticsLoading, activeUsers, eventsPublished, jobsPosted]);

  const resolvedOverviewStats = useMemo(() => overviewStats.map((stat) => {
    if (stat.title !== 'Total Alumni') return stat;
    const value = alumniCountLoading
      ? '—'
      : (alumniCount ?? 0).toLocaleString();
    return { ...stat, value };
  }), [overviewStats, alumniCountLoading, alumniCount]);

  const [userEngagementData, setUserEngagementData] = useState([]);
  const [userEngagementError, setUserEngagementError] = useState(null);

  // Fetch user engagement chart from real RPC
  useEffect(() => {
    let mounted = true;
    (async () => {
      try {
        const data = await adminRpc('get_admin_registration_chart', { p_days: 90 });
        if (!mounted) return;
        if (!data) {
          return;
        }
        if (Array.isArray(data)) {
          setUserEngagementData(data.map((row) => ({
            month: row.date || row.week || row.month || '',
            registrations: row.registrations ?? row.count ?? 0,
            activeUsers: row.active_users ?? row.actives ?? 0,
            newConnections: row.new_connections ?? 0,
          })));
        }
      } catch (e) {
        if (!mounted) return;
        logger.error('User engagement chart error:', e);
        setUserEngagementError('Failed to load user engagement chart data.');
      }
    })();
    return () => { mounted = false; };
  }, []);

  // News analytics state
  const [newsAnalytics, setNewsAnalytics] = useState({
    viewsOverTime: [],
    popularNews: [],
    categoryStats: [],
    adminStats: [],
    loading: true,
    error: null
  });

  const [kpiError, setKpiError] = useState(null);
  const [eventMetrics, setEventMetrics] = useState([
    {
      title: 'Total Events',
      value: '—',
      change: '',
      description: 'Events created this period'
    },
    {
      title: 'Total Attendees',
      value: '—',
      change: '',
      description: "People with 'going' or 'attended' status (stable)"
    },
    {
      title: 'Average RSVP Rate',
      value: '—',
      change: '',
      description: 'RSVP to event ratio'
    },
    {
      title: 'Event Satisfaction',
      value: '—',
      change: '',
      description: 'Average rating'
    }
  ]);

  // Fetch canonical approved alumni count once using backend RPC
  useEffect(() => {
    let mounted = true;
    (async () => {
      try {
        setAlumniCountLoading(true);
        const data = await adminRpc('get_alumni_approved_count');
        if (!mounted) return;
        const count = typeof data === 'number' ? data : 0;
        setAlumniCount(count);
      } catch (e) {
        if (!mounted) return;
        logger.error('Alumni count RPC error:', e);
        setAlumniCount(null);
      } finally {
        if (mounted) {
          setAlumniCountLoading(false);
        }
      }
    })();
    return () => {
      mounted = false;
    };
  }, []);

  // Fetch News Analytics
  useEffect(() => {
    let mounted = true;
    (async () => {
      try {
        setNewsAnalytics((prev) => ({ ...prev, loading: true, error: null }));
        const [viewsData, popularData, catData, statsData] = await Promise.all([
          adminRpc('get_news_views_over_time', { p_days: 30 }).catch(() => []),
          adminRpc('get_popular_news', { p_limit: 10, p_days: 30 }).catch(() => []),
          adminRpc('get_news_category_stats').catch(() => []),
          adminRpc('get_news_admin_stats').catch(() => []),
        ]);
        if (!mounted) return;
        setNewsAnalytics({
          viewsOverTime: viewsData,
          popularNews: popularData,
          categoryStats: catData,
          adminStats: statsData,
          loading: false,
          error: null
        });
      } catch (e) {
        if (!mounted) return;
        logger.error('News analytics fetch error:', e);
        setNewsAnalytics((prev) => ({ ...prev, loading: false, error: 'Failed to load news analytics' }));
      }
    })();
    return () => { mounted = false; };
  }, []);

  // Fetch stable Total Attendees KPI: rows where status IN ('going','attended'); avoid joins
  useEffect(() => {
    let isMounted = true;
    const fetchKpis = async () => {
      try {
        // Total attendees (stable): count rows in event_attendees with statuses
        const attendeesCount = await adminTableCount('event_attendees', [
          { column: 'attendance_status', op: 'in', value: ['going', 'attended'] },
        ]);

        // Total events in period (optional; using overall count as placeholder)
        const eventsCount = await adminTableCount('events');

        // Real metrics: RSVP Rate and Event Satisfaction
        const [rsvpData, satData] = await Promise.all([
          adminRpc('get_rsvp_rate'),
          adminRpc('get_event_satisfaction'),
        ]);

        if (!isMounted) return;
        setEventMetrics((prev) => prev.map((m) => {
          if (m.title === 'Total Attendees') {
            return { ...m, value: attendeesCount?.toLocaleString?.() || String(attendeesCount ?? '0') };
          }
          if (m.title === 'Total Events') {
            return { ...m, value: eventsCount?.toLocaleString?.() || String(eventsCount ?? '0') };
          }
          if (m.title === 'Average RSVP Rate') {
            return { ...m, value: rsvpData != null ? rsvpData + '%' : '—' };
          }
          if (m.title === 'Event Satisfaction') {
            return { ...m, value: satData != null ? satData + '/5' : '—' };
          }
          return m;
        }));
      } catch (e) {
        // Keep defaults if an error occurs
        logger.error('Error fetching KPIs:', e);
        setKpiError('Some KPIs failed to load. Showing default values.');
      }
    };
    fetchKpis();
    return () => { isMounted = false; };
  }, [selectedPeriod]);

  // Fetch Overview KPIs and Recent Activity from RPCs
  useEffect(() => {
    let mounted = true;
    (async () => {
      try {
        const ov = await adminRpc('get_user_analytics');
        const recent = await adminRpc('get_recent_activity', { p_limit: 5 });
        if (!mounted) return;
        setOverviewRpc(ov || null);
        setRecentRpc(recent || []);
      } catch (e) {
        logger.error('RPC analytics fetch error:', e);
      }
    })();
    return () => { mounted = false; };
  }, []);

  const [realJobMetrics, setRealJobMetrics] = useState({ successRate: '—', avgTimeToFill: '—' });

  useEffect(() => {
    let mounted = true;
    (async () => {
      try {
        const [sr, tf] = await Promise.all([
          adminRpc('get_job_success_rate', { p_days: 90 }),
          adminRpc('get_avg_time_to_fill', { p_days: 90 }),
        ]);
        if (!mounted) return;
        setRealJobMetrics({
          successRate: sr?.success_rate != null ? sr.success_rate + '%' : '—',
          avgTimeToFill: tf != null ? tf + ' days' : '—',
        });
      } catch (e) {
        logger.error('Real job metrics fetch error:', e);
      }
    })();
    return () => { mounted = false; };
  }, []);

  // P2 fix: Wrap in useMemo to avoid recompute on every render
  const jobMetrics = useMemo(() => [
    {
      title: 'Job Postings',
      value: analyticsLoading ? '—' : (jobsPosted ?? 0).toLocaleString(),
      change: '',
      description: 'Active job listings'
    },
    {
      title: 'Applications (30d)',
      value: analyticsLoading ? '—' : (applications30d ?? 0).toLocaleString(),
      change: '',
      description: 'Applications in last 30 days'
    },
    {
      title: 'Success Rate',
      value: realJobMetrics.successRate,
      change: '',
      description: 'Applications to hire ratio (90d)'
    },
    {
      title: 'Avg. Time to Fill',
      value: realJobMetrics.avgTimeToFill,
      change: '',
      description: 'Days to fill position (90d)'
    }
  ], [analyticsLoading, jobsPosted, applications30d, realJobMetrics]);

  const [realMentorshipMetrics, setRealMentorshipMetrics] = useState({
    requestsThisMonth: '—', successRate: '—', avgRating: '—'
  });

  useEffect(() => {
    let mounted = true;
    (async () => {
      try {
        const [reqCount, msr, ar] = await Promise.all([
          adminRpc('get_mentorship_requests_this_month'),
          adminRpc('get_mentorship_success_rate', { p_days: 90 }),
          adminRpc('get_avg_session_rating'),
        ]);
        if (!mounted) return;
        setRealMentorshipMetrics({
          requestsThisMonth: reqCount != null ? Number(reqCount).toLocaleString() : '—',
          successRate: msr != null ? msr + '%' : '—',
          avgRating: ar != null ? ar + '/5' : '—',
        });
      } catch (e) {
        logger.error('Real mentorship metrics fetch error:', e);
      }
    })();
    return () => { mounted = false; };
  }, []);

  // P2 fix: Wrap in useMemo to avoid recompute on every render
  const mentorshipMetrics = useMemo(() => [
    {
      title: 'Active Mentorships',
      value: analyticsLoading ? '—' : (mentorshipsActive ?? 0).toLocaleString(),
      change: '',
      description: 'Currently active mentorships'
    },
    {
      title: 'Mentorship Requests',
      value: realMentorshipMetrics.requestsThisMonth,
      change: '',
      description: 'Total requests this month'
    },
    {
      title: 'Success Rate',
      value: realMentorshipMetrics.successRate,
      change: '',
      description: 'Completed mentorships (90d)'
    },
    {
      title: 'Avg. Session Rating',
      value: realMentorshipMetrics.avgRating,
      change: '',
      description: 'Mentor session rating'
    }
  ], [analyticsLoading, mentorshipsActive, realMentorshipMetrics]);

  const [topContent, setTopContent] = useState([]);

  // Fetch top content from popular news RPC
  useEffect(() => {
    let mounted = true;
    (async () => {
      try {
        const data = await adminRpc('get_popular_news', { p_limit: 5, p_days: 30 });
        if (!mounted) return;
        if (Array.isArray(data)) {
          setTopContent(data.map((row) => ({
            title: row.title || 'Untitled',
            views: row.views ?? row.view_count ?? 0,
            engagement: row.comments ?? row.comment_count ?? 0,
          })));
        }
      } catch (e) {
        logger.error('Top content fetch error:', e);
      }
    })();
    return () => { mounted = false; };
  }, []);

  // P2 fix: Wrap helper functions in useCallback
  const getActivityIcon = useCallback((activityType) => {
    const typeMap = {
      'user_registration': { icon: UsersIcon, color: 'bg-blue-100', iconColor: 'text-blue-600' },
      'event_created': { icon: CalendarIcon, color: 'bg-purple-100', iconColor: 'text-purple-600' },
      'event_rsvp': { icon: CalendarIcon, color: 'bg-purple-100', iconColor: 'text-purple-600' },
      'job_posted': { icon: BriefcaseIcon, color: 'bg-slate-100', iconColor: 'text-slate-600' },
      'job_application': { icon: BriefcaseIcon, color: 'bg-slate-100', iconColor: 'text-slate-600' },
      'connection_request': { icon: UserGroupIcon, color: 'bg-ocean-100', iconColor: 'text-ocean-600' },
      'connection_accepted': { icon: UserGroupIcon, color: 'bg-green-100', iconColor: 'text-green-600' },
      'group_created': { icon: UserGroupIcon, color: 'bg-ocean-100', iconColor: 'text-ocean-600' },
      'group_joined': { icon: UserGroupIcon, color: 'bg-ocean-100', iconColor: 'text-ocean-600' },
      'mentorship_request': { icon: AcademicCapIcon, color: 'bg-indigo-100', iconColor: 'text-indigo-600' },
      'message_sent': { icon: ChatBubbleLeftRightIcon, color: 'bg-pink-100', iconColor: 'text-pink-600' },
    };
    return typeMap[activityType] || { icon: BellIcon, color: 'bg-gray-100', iconColor: 'text-gray-600' };
  }, []);

  const formatTimeAgo = useCallback((timestamp) => {
    if (!timestamp) return 'recently';
    const date = new Date(timestamp);
    const now = new Date();
    const diffMs = now - date;
    const diffMins = Math.floor(diffMs / 60000);
    const diffHours = Math.floor(diffMs / 3600000);
    const diffDays = Math.floor(diffMs / 86400000);

    if (diffMins < 1) return 'just now';
    if (diffMins < 60) return `${diffMins} min${diffMins > 1 ? 's' : ''} ago`;
    if (diffHours < 24) return `${diffHours} hour${diffHours > 1 ? 's' : ''} ago`;
    return `${diffDays} day${diffDays > 1 ? 's' : ''} ago`;
  }, []);

  // P2 fix: Wrap static arrays in useMemo
  const periods = useMemo(() => [
    { value: '7d', label: 'Last 7 days' },
    { value: '30d', label: 'Last 30 days' },
    { value: '90d', label: 'Last 3 months' },
    { value: '1y', label: 'Last year' }
  ], []);

  const tabs = useMemo(() => [
    { id: 'overview', label: 'Overview', icon: ChartBarIcon },
    { id: 'users', label: 'Users', icon: UsersIcon },
    { id: 'events', label: 'Events', icon: CalendarIcon },
    { id: 'jobs', label: 'Jobs', icon: BriefcaseIcon },
    { id: 'mentorship', label: 'Mentorship', icon: AcademicCapIcon },
    { id: 'news', label: 'News', icon: NewspaperIcon }
  ], []);

  // P1 fix: Defense-in-depth — verify admin role at component level
  const { isAdminLike } = usePermissions();
  if (!isAdminLike) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  const MetricCard = ({ metric }) => (
    <div className="glass-card rounded-lg p-6">
      <div className="flex items-center justify-between">
        <div>
          <p className="text-sm font-medium text-gray-600">{metric.title}</p>
          <p className="text-2xl font-bold text-gray-900">{metric.value}</p>
          {metric.description && (
            <p className="text-sm text-gray-500 mt-1">{metric.description}</p>
          )}
        </div>
        <div className={`flex items-center ${
          metric.change.startsWith('+') ? 'text-green-600' :
          metric.change.startsWith('-') ? 'text-red-600' : 'text-gray-600'
        }`}>
          {metric.change.startsWith('+') ? (
            <ArrowTrendingUpIcon className="w-4 h-4 mr-1" />
          ) : metric.change.startsWith('-') ? (
            <ArrowTrendingDownIcon className="w-4 h-4 mr-1" />
          ) : null}
          <span className="text-sm font-medium">{metric.change}</span>
        </div>
      </div>
    </div>
  );

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="glass-card rounded-lg p-6">
        <div className="flex flex-wrap items-center justify-between gap-4">
          <div>
            <h1 className="text-2xl font-bold text-gray-900 mb-2">Analytics Dashboard</h1>
            <p className="text-gray-600">Monitor platform performance and user engagement</p>
          </div>
          <div className="flex flex-wrap items-center gap-3">
            <select
              value={selectedPeriod}
              onChange={(e) => setSelectedPeriod(e.target.value)}
              className="form-input px-3 py-2 rounded-lg text-sm"
            >
              {periods.map(period => (
                <option key={period.value} value={period.value}>{period.label}</option>
              ))}
            </select>
            <button
              className="btn-ocean px-4 py-2 rounded-lg text-sm"
              disabled={!canExport}
              title={!canExport ? blockReason : 'Export analytics report'}
              aria-label="Export analytics report"
              onClick={() => {
                if (!canExport) return;
                // Fixed schema export — consistent columns regardless of which RPCs returned data
                const rows = [];
                const safeVal = (v) => (v === null || v === undefined ? '' : String(v));

                // Section 1: Overview RPC metrics (fixed column set)
                if (overviewRpc) {
                  rows.push({ section: 'Overview', metric: 'total_alumni', value: safeVal(overviewRpc.total_alumni) });
                  rows.push({ section: 'Overview', metric: 'pending_user_approvals', value: safeVal(overviewRpc.pending_user_approvals) });
                  rows.push({ section: 'Overview', metric: 'active_mentorships', value: safeVal(overviewRpc.active_mentorships) });
                  rows.push({ section: 'Overview', metric: 'jobs_this_month', value: safeVal(overviewRpc.jobs_this_month) });
                  rows.push({ section: 'Overview', metric: 'events_this_month', value: safeVal(overviewRpc.events_this_month) });
                }

                // Section 2: Hook-based metrics (fixed column set)
                if (metrics) {
                  rows.push({ section: 'Metrics', metric: 'active_users', value: safeVal(metrics.active_users) });
                  rows.push({ section: 'Metrics', metric: 'jobs_posted', value: safeVal(metrics.jobs_posted) });
                  rows.push({ section: 'Metrics', metric: 'applications_30d', value: safeVal(metrics.applications_30d) });
                  rows.push({ section: 'Metrics', metric: 'events_published', value: safeVal(metrics.events_published) });
                  rows.push({ section: 'Metrics', metric: 'groups_public', value: safeVal(metrics.groups_public) });
                  rows.push({ section: 'Metrics', metric: 'mentorships_active', value: safeVal(metrics.mentorships_active) });
                  rows.push({ section: 'Metrics', metric: 'user_approvals_pending', value: safeVal(metrics.user_approvals_pending) });
                }

                // Section 3: Recent activity (fixed column set)
                if (recentRpc?.length) {
                  recentRpc.forEach((r) => {
                    rows.push({
                      section: 'Recent Activity',
                      metric: safeVal(r.activity_type),
                      value: safeVal(r.title),
                      created_at: safeVal(r.created_at),
                    });
                  });
                }

                downloadCSV('analytics_overview.csv', rows);
              }}
            >
              Export Report
            </button>
            <button
              className="btn-ocean px-4 py-2 rounded-lg text-sm"
              onClick={refetchAnalytics}
              disabled={analyticsLoading}
              aria-label="Refresh analytics data"
            >
              {analyticsLoading ? 'Refreshing...' : 'Refresh'}
            </button>
          </div>
        </div>
        {analyticsError && (
          <div className="mt-4 p-3 bg-red-50 border border-red-200 rounded-lg">
            <p className="text-sm text-red-600">Error loading analytics: {analyticsError}</p>
          </div>
        )}
      </div>

      {/* Tabs */}
      <div className="glass-card rounded-lg">
        <div className="border-b border-gray-200">
          <nav className="flex flex-wrap">
            {tabs.map((tab) => {
              const Icon = tab.icon;
              return (
                <button
                  key={tab.id}
                  onClick={() => setSelectedTab(tab.id)}
                  className={`flex-1 flex items-center justify-center px-6 py-4 text-sm font-medium ${
                    selectedTab === tab.id
                      ? 'text-ocean-600 border-b-2 border-ocean-600 bg-ocean-50'
                      : 'text-gray-500 hover:text-gray-700 hover:bg-gray-50'
                  }`}
                >
                  <Icon className="w-5 h-5 mr-2" />
                  {tab.label}
                </button>
              );
            })}
          </nav>
        </div>

        <div className="p-6">
          {/* Overview Tab */}
          {selectedTab === 'overview' && (
            <div className="space-y-6">
              {/* Key Metrics */}
              {analyticsLoading && !metrics ? (
                <div className="flex items-center justify-center py-12" role="status" aria-live="polite">
                  <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-600"></div>
                  <span className="ml-3 text-gray-600">Loading analytics...</span>
                </div>
              ) : (
                <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
                  {resolvedOverviewStats.map((stat, index) => {
                    const Icon = stat.icon;
                    const isTotalAlumni = stat.title === 'Total Alumni';
                    const displayedValue = isTotalAlumni
                      ? (alumniCountLoading ? '–' : (alumniCount ?? 0).toLocaleString())
                      : stat.value;
                    return (
                      <div key={index} className="glass-card rounded-lg p-6">
                        <div className="flex items-center justify-between">
                          <div>
                            <p className="text-sm font-medium text-gray-600">{stat.title}</p>
                            <p className="text-2xl font-bold text-gray-900">{displayedValue}</p>
                          </div>
                          <div className={`p-3 rounded-lg ${stat.bgColor}`}>
                            <Icon className={`w-6 h-6 ${stat.color}`} />
                          </div>
                        </div>
                        {stat.change && (
                        <div className="mt-4 flex items-center">
                          {stat.trend === 'up' ? (
                            <ArrowTrendingUpIcon className="w-4 h-4 text-green-500 mr-1" />
                          ) : (
                            <ArrowTrendingDownIcon className="w-4 h-4 text-red-500 mr-1" />
                          )}
                          <span className={`text-sm font-medium ${
                            stat.trend === 'up' ? 'text-green-600' : 'text-red-600'
                          }`}>
                            {stat.change}
                          </span>
                          <span className="text-sm text-gray-500 ml-1">vs last period</span>
                        </div>
                        )}
                      </div>
                    );
                  })}
                </div>
              )}

              {/* Charts and Tables */}
              <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
                {/* User Engagement Chart */}
                <div className="glass-card rounded-lg p-6">
                  <h3 className="text-lg font-semibold text-gray-900 mb-4">User Engagement</h3>
                  {userEngagementError && (
                    <p role="alert" className="text-sm text-red-600 mb-3">{userEngagementError}</p>
                  )}
                  <div className="space-y-4">
                    {userEngagementData.map((data, index) => (
                      <div key={index} className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                        <span className="text-sm font-medium text-gray-600">{data.month}</span>
                        <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-sm">
                          <div className="flex items-center">
                            <div className="w-3 h-3 bg-blue-500 rounded-full mr-2"></div>
                            <span>Registrations: {data.registrations ?? 0}</span>
                          </div>
                          <div className="flex items-center">
                            <div className="w-3 h-3 bg-green-500 rounded-full mr-2"></div>
                            <span>Active Users: {data.activeUsers ?? 0}</span>
                          </div>
                          <div className="flex items-center">
                            <div className="w-3 h-3 bg-purple-500 rounded-full mr-2"></div>
                            <span>New Connections: {data.newConnections ?? 0}</span>
                          </div>
                        </div>
                      </div>
                    ))}
                  </div>
                </div>

                {/* Top Content */}
                <div className="glass-card rounded-lg p-6">
                  <h3 className="text-lg font-semibold text-gray-900 mb-4">Top Content</h3>
                  <div className="space-y-4">
                    {topContent.map((content, index) => (
                      <div key={index} className="flex flex-col sm:flex-row sm:items-center justify-between p-3 bg-gray-50 rounded-lg gap-2">
                        <div className="flex-1 min-w-0">
                          <h4 className="font-medium text-gray-900 text-sm">{content.title}</h4>
                          <p className="text-xs text-gray-600">{content.type} • {content.category}</p>
                        </div>
                        <div className="text-left sm:text-right">
                          <p className="text-sm font-medium text-gray-900">{content.views} views</p>
                          <p className="text-xs text-green-600">{content.engagement} engagement</p>
                        </div>
                      </div>
                    ))}
                  </div>
                </div>
              </div>

              {/* Recent Activities */}
              <div className="glass-card rounded-lg p-6">
                <div className="flex items-center justify-between mb-6">
                  <h3 className="text-lg font-semibold text-gray-900">Recent Activities</h3>
                  <span className="text-xs text-gray-500 bg-gray-100 px-2 py-1 rounded-full">Last 5</span>
                </div>
                {recentRpc && recentRpc.length > 0 ? (
                  <div className="space-y-3">
                    {recentRpc.slice(0, 5).map((activity, index) => {
                      const { icon: Icon, color, iconColor } = getActivityIcon(activity.activity_type);
                      return (
                        <div
                          key={`${activity.activity_type}-${activity.created_at}-${index}`}
                          className="group flex items-start space-x-4 p-3 rounded-xl hover:bg-ocean-50 transition-colors duration-200 border border-transparent hover:border-ocean-200"
                        >
                          <div className={`flex-shrink-0 w-10 h-10 ${color} rounded-full flex items-center justify-center transition-transform duration-200 group-hover:scale-110`}>
                            <Icon className={`w-5 h-5 ${iconColor}`} />
                          </div>
                          <div className="flex-1 min-w-0">
                            <p className="text-sm font-medium text-gray-900 truncate">
                              {activity.title || activity.activity_type.replace(/_/g, ' ')}
                            </p>
                            <p className="text-xs text-gray-600 mt-0.5">
                              {activity.description || activity.activity_type.replace(/_/g, ' ')}
                            </p>
                            <div className="flex items-center mt-1.5 space-x-2">
                              <span className="inline-flex items-center text-xs text-gray-500">
                                <svg className="w-3 h-3 mr-1" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                  <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" />
                                </svg>
                                {formatTimeAgo(activity.created_at)}
                              </span>
                              <span className="text-gray-300">•</span>
                              <span className="text-xs text-ocean-600 font-medium capitalize">
                                {activity.activity_type.replace(/_/g, ' ')}
                              </span>
                            </div>
                          </div>
                        </div>
                      );
                    })}
                  </div>
                ) : (
                  <div className="text-center py-8">
                    <BellIcon className="w-12 h-12 text-gray-300 mx-auto mb-3" />
                    <p className="text-sm text-gray-500">No recent activity</p>
                    <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                      Activity will appear here as users interact with the platform.
                    </div>
                  </div>
                )}
              </div>
            </div>
          )}

          {/* Events Tab */}
          {selectedTab === 'events' && (
            <div className="space-y-6">
              <h3 className="text-lg font-semibold text-gray-900">Event Analytics</h3>
              {kpiError && (
                <p role="alert" className="text-sm text-slate-600">{kpiError}</p>
              )}
              <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
                {eventMetrics.map((metric, index) => (
                  <MetricCard key={index} metric={metric} />
                ))}
              </div>
            </div>
          )}

          {/* Jobs Tab */}
          {selectedTab === 'jobs' && (
            <div className="space-y-6">
              <h3 className="text-lg font-semibold text-gray-900">Job Portal Analytics</h3>
              <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
                {jobMetrics.map((metric, index) => (
                  <MetricCard key={index} metric={metric} />
                ))}
              </div>
            </div>
          )}

          {/* Mentorship Tab */}
          {selectedTab === 'mentorship' && (
            <div className="space-y-6">
              <h3 className="text-lg font-semibold text-gray-900">Mentorship Program Analytics</h3>
              <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
                {mentorshipMetrics.map((metric, index) => (
                  <MetricCard key={index} metric={metric} />
                ))}
              </div>
            </div>
          )}

          {/* Users Tab */}
          {selectedTab === 'users' && (
            <div className="space-y-6">
              <h3 className="text-lg font-semibold text-gray-900">User Analytics</h3>
              <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
                <div className="glass-card rounded-lg p-6">
                  <h4 className="font-medium text-gray-900 mb-4">User Growth</h4>
                  <div className="space-y-2">
                    <div className="flex justify-between">
                      <span className="text-sm text-gray-600">New Users</span>
                      <span className="text-sm font-medium">{metrics?.newUsers != null ? `+${metrics.newUsers} this month` : '—'}</span>
                    </div>
                    <div className="flex justify-between">
                      <span className="text-sm text-gray-600">Total Alumni</span>
                      <span className="text-sm font-medium">{alumniCountLoading ? '–' : (alumniCount ?? 0).toLocaleString()}</span>
                    </div>
                    <div className="flex justify-between">
                      <span className="text-sm text-gray-600">Active Users</span>
                      <span className="text-sm font-medium">{analyticsLoading ? '–' : (activeUsers ?? 0).toLocaleString()}</span>
                    </div>
                  </div>
                </div>

                <div className="glass-card rounded-lg p-6">
                  <h4 className="font-medium text-gray-900 mb-4">Pending Approvals</h4>
                  <div className="space-y-2">
                    <div className="flex justify-between">
                      <span className="text-sm text-gray-600">Pending Users</span>
                      <span className="text-sm font-medium">{analyticsLoading ? '–' : (userApprovalsPending ?? 0).toLocaleString()}</span>
                    </div>
                    <div className="flex justify-between">
                      <span className="text-sm text-gray-600">Public Groups</span>
                      <span className="text-sm font-medium">{analyticsLoading ? '–' : (groupsPublic ?? 0).toLocaleString()}</span>
                    </div>
                    <div className="flex justify-between">
                      <span className="text-sm text-gray-600">Active Mentorships</span>
                      <span className="text-sm font-medium">{analyticsLoading ? '–' : (mentorshipsActive ?? 0).toLocaleString()}</span>
                    </div>
                  </div>
                </div>

                <div className="glass-card rounded-lg p-6">
                  <h4 className="font-medium text-gray-900 mb-4">User Demographics</h4>
                  <div className="text-center py-6 text-sm text-gray-500">
                    <p>Demographics data is not available yet.</p>
                    <p className="mt-1 text-xs">Connect a demographics data source to see distribution by department.</p>
                  </div>
                </div>
              </div>
            </div>
          )}

          {/* News Tab */}
          {selectedTab === 'news' && (
            <div className="space-y-6">
              <h3 className="text-lg font-semibold text-gray-900">News & Announcements Analytics</h3>

              {newsAnalytics.loading ? (
                <div className="h-64 flex items-center justify-center text-gray-400">Loading news analytics...</div>
              ) : newsAnalytics.error ? (
                <div className="bg-red-50 border border-red-200 rounded-xl p-6 text-center">
                  <p className="text-red-700">{newsAnalytics.error}</p>
                </div>
              ) : (
                <>
                  {/* Stats Row */}
                  <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
                    {newsAnalytics.adminStats.map((stat) => (
                      <div key={stat.status} className="glass-card rounded-lg p-4">
                        <p className="text-2xl font-bold text-gray-900">{stat.count}</p>
                        <p className="text-sm text-gray-500 capitalize">{stat.status}</p>
                      </div>
                    ))}
                  </div>

                  {/* Popular Articles */}
                  <div className="glass-card rounded-lg p-6">
                    <h4 className="font-medium text-gray-900 mb-4">Popular Articles (30 days)</h4>
                    {newsAnalytics.popularNews.length === 0 ? (
                      <p className="text-gray-500 text-sm text-center py-4">No view data yet</p>
                    ) : (
                      <div className="space-y-3">
                        {newsAnalytics.popularNews.map((article, idx) => (
                          <div key={article.id} className="flex items-center justify-between p-3 bg-gray-50 rounded-lg">
                            <div className="flex items-center gap-3">
                              <span className="text-sm font-medium text-gray-400 w-5">{idx + 1}</span>
                              <div>
                                <p className="text-sm font-medium text-gray-900 truncate max-w-md">{article.title}</p>
                                <p className="text-xs text-gray-500">{article.total_views} total views</p>
                              </div>
                            </div>
                            <span className="text-sm font-medium text-ocean-600">{article.view_count}</span>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>

                  {/* Category Breakdown */}
                  <div className="glass-card rounded-lg p-6">
                    <h4 className="font-medium text-gray-900 mb-4">Category Breakdown</h4>
                    {newsAnalytics.categoryStats.length === 0 ? (
                      <div className="py-4">
                        <p className="text-gray-500 text-sm text-center">No categories</p>
                        <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }} className="text-center">
                          Assign categories to news articles to see a breakdown here.
                        </div>
                      </div>
                    ) : (
                      <div className="space-y-2">
                        {newsAnalytics.categoryStats.map((cat) => (
                          <div key={cat.category_name} className="flex justify-between items-center p-2 bg-gray-50 rounded-lg">
                            <span className="text-sm text-gray-700">{cat.category_name}</span>
                            <div className="flex items-center gap-4">
                              <span className="text-xs text-gray-500">{cat.article_count} articles</span>
                              <span className="text-xs font-medium text-ocean-600">{cat.total_views} views</span>
                            </div>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>
                </>
              )}
            </div>
          )}
        </div>
      </div>
    </div>
  );
};

export default Analytics;


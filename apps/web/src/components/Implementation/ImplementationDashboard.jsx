/**
 * ImplementationDashboard.jsx
 *
 * Home dashboard for the implementation_officer role.
 * Shows:
 *   - KPI cards (active onboardings, completed this month, failed/blocked, avg time)
 *   - Onboarding queue table (sortable by status, started_at)
 *   - Quick actions (view queue, view tenant)
 *
 * Route: /implementation
 * Permission: platform.tenants.manage.io
 *
 * FSRD Batch 2 — Built 2026-08-01.
 */

import React, { useState, useMemo, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  ClipboardDocumentCheckIcon,
  RocketLaunchIcon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
  ClockIcon,
  ArrowRightIcon,
  BuildingOffice2Icon,
  HeartIcon,
  CurrencyDollarIcon,
} from '@heroicons/react/24/outline';
import StatCard from '../shared/StatCard';

dayjs.extend(relativeTime);

const STATUS_META = {
  in_progress: { label: 'In Progress', color: 'bg-slate-100 text-slate-800', dot: 'bg-slate-500' },
  completed: { label: 'Completed', color: 'bg-slate-100 text-slate-800', dot: 'bg-slate-700' },
  failed: { label: 'Failed', color: 'bg-slate-200 text-slate-900', dot: 'bg-slate-900' },
  abandoned: { label: 'Abandoned', color: 'bg-gray-100 text-gray-800', dot: 'bg-slate-400' },
};

const STEP_LABELS = {
  welcome: 'Welcome',
  tenant_setup: 'Institution Setup',
  admin_account: 'Admin Account',
  branding: 'Branding',
  features: 'Feature Configuration',
  review: 'Review',
  complete: 'Complete',
};

export default function ImplementationDashboard() {
  const { profile, hasPermission, hasAnyPermission } = useAuth();
  const [sessions, setSessions] = useState([]);
  const [tenants, setTenants] = useState({});
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [statusFilter, setStatusFilter] = useState('');

  // Reverse-audit fix G15: Only show cross-role nav links the user can actually access.
  // IO has .io but not .csm or .am — showing those links would cause access-denied redirects.
  // PO/PA with platform.tenants.manage (parent) can access all three.
  const canAccessCSM = hasAnyPermission(['platform.tenants.manage.csm', 'platform.tenants.manage', 'access:all']);
  const canAccessAM = hasAnyPermission(['platform.tenants.manage.am', 'platform.tenants.manage', 'access:all']);

  const fetchDashboard = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const { data: sessData, error: sessError } = await supabase
        .from('onboarding_sessions')
        .select(`
          id,
          tenant_id,
          current_step,
          step_state,
          status,
          started_at,
          completed_at,
          last_advanced_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('updated_at', { ascending: false })
        .limit(50);

      if (sessError) throw sessError;
      setSessions(sessData || []);

      const tenantMap = {};
      (sessData || []).forEach((s) => {
        if (s.tenants) tenantMap[s.tenant_id] = s.tenants;
      });
      setTenants(tenantMap);
    } catch (err) {
      logger.error('ImplementationDashboard fetch error:', err);
      setError(err.message || 'Failed to load onboarding data');
    } finally {
      setLoading(false);
    }
  }, []);

  React.useEffect(() => {
    fetchDashboard();
  }, [fetchDashboard]);

  const stats = useMemo(() => {
    const active = sessions.filter((s) => s.status === 'in_progress').length;
    const completed = sessions.filter((s) => s.status === 'completed').length;
    const failed = sessions.filter((s) => s.status === 'failed' || s.status === 'abandoned').length;
    const completedThisMonth = sessions.filter(
      (s) => s.status === 'completed' && s.completed_at && dayjs(s.completed_at).isAfter(dayjs().subtract(30, 'day'))
    ).length;
    return { active, completed, failed, completedThisMonth, total: sessions.length };
  }, [sessions]);

  const filteredSessions = useMemo(() => {
    if (!statusFilter) return sessions;
    return sessions.filter((s) => s.status === statusFilter);
  }, [sessions, statusFilter]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <div>
          <h1 className="text-xl font-semibold text-gray-900">Implementation Dashboard</h1>
          <p className="text-sm text-gray-800 mt-1">Track and manage tenant onboarding sessions</p>
        </div>
        <Link
          to="/implementation/onboarding"
          className="inline-flex items-center gap-2 rounded-md bg-slate-800 px-4 py-2 text-sm font-medium text-white shadow-sm hover:bg-teal-700 focus:outline-none focus:ring-2 focus:ring-slate-500"
        >
          View Full Queue
          <ArrowRightIcon className="w-4 h-4" />
        </Link>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard icon={RocketLaunchIcon} label="Active Onboardings" value={stats.active} subtext="In progress now" tone="blue" monochrome emptyGuidance="No tenants currently onboarding" />
        <StatCard icon={CheckCircleIcon} label="Completed (30d)" value={stats.completedThisMonth} subtext="Last 30 days" tone="emerald" monochrome emptyGuidance="No completions in the last 30 days" />
        <StatCard icon={ExclamationTriangleIcon} label="Failed / Abandoned" value={stats.failed} subtext="Needs attention" tone="red" monochrome emptyGuidance="No failed or abandoned sessions" />
        <StatCard icon={ClipboardDocumentCheckIcon} label="Total Sessions" value={stats.total} subtext="All time" tone="teal" monochrome emptyGuidance="No onboarding sessions yet" />
      </div>

      {/* Cross-role navigation (G15 fix — permission-gated to prevent access-denied redirects) */}
      {(canAccessCSM || canAccessAM) && (
        <div className="flex flex-wrap gap-2 text-xs">
          {canAccessCSM && (
            <Link to="/customer-success" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
              <HeartIcon className="w-3.5 h-3.5" /> Customer Success
            </Link>
          )}
          {canAccessAM && (
            <Link to="/account-management" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
              <CurrencyDollarIcon className="w-3.5 h-3.5" /> Account Management
            </Link>
          )}
        </div>
      )}

      {/* Onboarding Queue Preview */}
      <div className="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden">
        <div className="flex items-center justify-between px-5 py-4 border-b border-slate-200">
          <h2 className="text-sm font-semibold text-gray-900">Recent Onboarding Sessions</h2>
          <select
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
            aria-label="Filter by session status"
            className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-slate-500"
          >
            <option value="">All statuses</option>
            {Object.entries(STATUS_META).map(([k, v]) => (
              <option key={k} value={k}>{v.label}</option>
            ))}
          </select>
        </div>

        {loading && (
          <div className="p-8 space-y-3 animate-pulse" role="status" aria-live="polite">
            <div className="h-12 bg-gray-200 rounded w-full" />
            <div className="h-12 bg-gray-200 rounded w-full" />
            <div className="h-12 bg-gray-200 rounded w-full" />
          </div>
        )}

        {error && (
          <div className="p-6" role="alert">
            <div className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
              Could not load onboarding sessions: {error}
            </div>
            <button
              type="button"
              onClick={fetchDashboard}
              className="mt-3 text-sm text-slate-800 hover:text-slate-900 font-medium"
            >
              Retry
            </button>
          </div>
        )}

        {!loading && !error && filteredSessions.length === 0 && (
          <div className="text-center py-12">
            <ClipboardDocumentCheckIcon className="mx-auto h-12 w-12 text-gray-400" />
            <h3 className="mt-2 text-sm font-medium text-gray-900">No onboarding sessions found</h3>
            <p className="mt-1 text-sm text-gray-800">
              {statusFilter
                ? 'Try a different status filter.'
                : 'When tenants are provisioned, their onboarding sessions will appear here.'}
            </p>
            {statusFilter && (
              <button
                type="button"
                onClick={() => setStatusFilter('')}
                className="mt-4 inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-800 shadow-sm hover:bg-gray-50"
              >
                Clear filter
              </button>
            )}
          </div>
        )}

        {!loading && !error && filteredSessions.length > 0 && (
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200 text-sm">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Institution</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Status</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Current Step</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Started</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Last Activity</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {filteredSessions.slice(0, 10).map((session) => {
                  const meta = STATUS_META[session.status] || STATUS_META.in_progress;
                  const tenantName = tenants[session.tenant_id]?.name || 'Unknown Institution';
                  const completedSteps = session.step_state?.completed_steps || [];
                  return (
                    <tr key={session.id} className="hover:bg-gray-50 transition">
                      <td className="px-4 py-3 whitespace-nowrap">
                        <div className="flex items-center gap-2">
                          <BuildingOffice2Icon className="w-4 h-4 text-gray-400" />
                          <span className="text-xs font-medium text-gray-900">{tenantName}</span>
                        </div>
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap">
                        <span className={`inline-flex items-center gap-1.5 rounded-full px-2 py-0.5 text-[11px] font-medium ${meta.color}`}>
                          <span className={`h-1.5 w-1.5 rounded-full ${meta.dot}`} />
                          {meta.label}
                        </span>
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap text-xs text-gray-800">
                        {STEP_LABELS[session.current_step] || session.current_step}
                        {completedSteps.length > 0 && (
                          <span className="text-gray-800 ml-1">({completedSteps.length} steps done)</span>
                        )}
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap text-xs text-gray-800" title={dayjs(session.started_at).format()}>
                        {dayjs(session.started_at).fromNow()}
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap text-xs text-gray-800" title={session.last_advanced_at ? dayjs(session.last_advanced_at).format() : ''}>
                        {session.last_advanced_at ? dayjs(session.last_advanced_at).fromNow() : '—'}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}

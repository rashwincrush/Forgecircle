import React, { useEffect, useState, useMemo, useCallback } from 'react';
import PropTypes from 'prop-types';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { usePermissions } from '../../hooks/usePermissions';
import { getPlatformDashboardSummary } from '../../api/dashboard';
import logger from '../../utils/logger';
import { formatCurrency } from '../../utils/money';
import { ROLE_LABELS } from '../../utils/roleLabels';
import {
  BuildingOffice2Icon,
  CurrencyDollarIcon,
  ArrowUpIcon,
  ArrowPathIcon,
  UsersIcon,
  ExclamationTriangleIcon,
  ShieldCheckIcon,
  TicketIcon,
  PlusIcon,
  ArrowRightOnRectangleIcon,
  GiftIcon,
  EnvelopeIcon,
} from '@heroicons/react/24/outline';
import '../Layout/v3-unified-components.css';

const packageColors = {
  alumni_connect: 'bg-slate-500',
  placements: 'bg-slate-1000',
  complete_campus: 'bg-slate-1000',
};

const toneBg = {
  blue: 'bg-slate-800',
  slate2: 'bg-slate-800',
  violet: 'bg-slate-800',
  red: 'bg-slate-800',
  teal: 'bg-slate-800',
};

const StatCard = React.memo(function StatCard({ icon: Icon, label, value, subtext, tone = 'teal' }) {
  return (
    <div className="v3-stat-card flex items-start gap-4 p-5 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
      <div className={`p-3 rounded-lg text-white shrink-0 ${toneBg[tone] || 'bg-slate-600'}`}>
        <Icon className="w-6 h-6" />
      </div>
      <div className="v3-stat-content min-w-0">
        <div className="v3-stat-label text-sm text-slate-800 font-medium">{label}</div>
        <div className="v3-stat-value text-2xl font-semibold text-slate-900 truncate">{value}</div>
        {subtext && <div className="v3-stat-change text-xs text-slate-800 mt-1">{subtext}</div>}
      </div>
    </div>
  );
});

const PackageBar = React.memo(function PackageBar({ dist }) {
  const total = useMemo(() => dist.reduce((sum, p) => sum + (p.count || 0), 0), [dist]);
  if (!dist.length) return <div className="text-sm text-slate-800">No package data.</div>;

  return (
    <div className="space-y-3">
      <div className="flex h-4 w-full overflow-hidden rounded-full bg-slate-100">
        {dist.map((pkg) => {
          const pct = total ? Math.round((pkg.count / total) * 100) : 0;
          return (
            <div
              key={pkg.package_key}
              className={`${packageColors[pkg.package_key] || 'bg-slate-400'} h-full`}
              style={{ width: `${pct}%` }}
              title={`${pkg.display_name}: ${pkg.count}`}
            />
          );
        })}
      </div>
      <div className="flex flex-wrap gap-3 text-sm">
        {dist.map((pkg) => (
          <div key={pkg.package_key} className="flex items-center gap-2">
            <span className={`inline-block w-2 h-2 rounded-full ${packageColors[pkg.package_key] || 'bg-slate-400'}`} />
            <span className="text-slate-800">{pkg.display_name || pkg.package_key}</span>
            <span className="font-medium text-slate-900">{pkg.count}</span>
          </div>
        ))}
      </div>
    </div>
  );
});

export default function PlatformDashboard() {
  const { user, profile, platformRole } = useAuth();
  const { isAdmin, hasPermission } = usePermissions();
  const userName = profile?.full_name || user?.email || 'Platform Admin';
  const roleLabel =
    ROLE_LABELS[platformRole] ||
    (isAdmin ? 'Program Admin' : 'Platform User');
  const hasAnyCta =
    hasPermission('platform.tenants.manage') ||
    hasPermission('platform.packages.manage') ||
    hasPermission('platform.users.invite');

  const [summary, setSummary] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const fetchSummary = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setError(null);
    try {
      const data = await Promise.race([
        getPlatformDashboardSummary(),
        new Promise((_, reject) => setTimeout(() => reject(new Error('timeout')), 10000)),
      ]);
      setSummary(data || {});
    } catch (err) {
      logger.error('PlatformDashboard summary error:', err);
      setError(err);
      // No toast — the inline alert with retry button is the single error surface
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchSummary();
  }, [fetchSummary]);

  const stats = summary || {};

  return (
    <div className="min-h-screen bg-slate-50 p-6 md:p-8">
      <header className="mb-8 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <div>
          <h1 className="text-2xl font-semibold text-slate-900">
            Welcome back, {userName.split(' ')[0] || 'Platform Admin'}
          </h1>
          <p className="text-slate-800 mt-1">Platform Operations overview.</p>
        </div>
        <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-sm font-medium bg-slate-100 text-slate-800 border border-slate-200">
          <ShieldCheckIcon className="w-4 h-4" />
          {roleLabel}
        </span>
      </header>

      {error && !loading && (
        <div className="mb-6 p-4 rounded-lg bg-slate-200 text-slate-900 flex items-center gap-3">
          <ExclamationTriangleIcon className="w-5 h-5" />
          <span>Some dashboard data could not load.</span>
          <button
            onClick={fetchSummary}
            className="ml-auto text-sm font-medium underline hover:no-underline flex items-center gap-1"
          >
            <ArrowPathIcon className="w-4 h-4" /> Retry
          </button>
        </div>
      )}

      {/* Top CTAs — role-aware */}
      {hasAnyCta && (
        <section className="mb-8 grid grid-cols-1 sm:grid-cols-3 gap-4">
          {hasPermission('platform.tenants.manage') && (
            <Link
              to="/platform/tenants/new"
              className="v3-btn v3-btn-primary justify-center"
            >
              <PlusIcon className="w-5 h-5" /> Create New Tenant
            </Link>
          )}
          {hasPermission('platform.packages.manage') && (
            <Link
              to="/platform/packages"
              className="v3-btn v3-btn-secondary justify-center"
            >
              <GiftIcon className="w-5 h-5" /> Manage Packages
            </Link>
          )}
          {hasPermission('platform.users.invite') && (
            <Link
              to="/platform/users"
              className="v3-btn v3-btn-secondary justify-center"
            >
              <EnvelopeIcon className="w-5 h-5" /> Invite User
            </Link>
          )}
        </section>
      )}

      {/* Stat cards */}
      <section className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 mb-8">
        <StatCard
          icon={BuildingOffice2Icon}
          label="Total Institutions"
          value={loading ? '—' : (stats.total_tenants ?? 0).toLocaleString()}
          subtext={loading ? '' : `${stats.active_tenants ?? 0} active (${stats.active_pct ?? 0}%)`}
          tone="blue"
        />
        <StatCard
          icon={CurrencyDollarIcon}
          label="MRR"
          value={loading ? '—' : formatCurrency(stats.mrr_cents ?? 0, stats.mrr_currency)}
          subtext="Monthly recurring revenue"
          tone="slate"
        />
        <StatCard
          icon={ArrowUpIcon}
          label="Active %"
          value={loading ? '—' : `${stats.active_pct ?? 0}%`}
          subtext={`of ${stats.total_tenants ?? 0} tenants`}
          tone="violet"
        />
        <StatCard
          icon={ExclamationTriangleIcon}
          label="Churn Risk"
          value={loading ? '—' : (stats.churn_risk_count ?? 0).toLocaleString()}
          subtext="Active tenants with expired base package"
          tone={stats.churn_risk_count > 0 ? 'red' : 'teal'}
        />
      </section>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        {/* Package distribution */}
        <section className="v3-card lg:col-span-2 bg-white rounded-xl border border-slate-200 p-6 shadow-sm">
          <h2 className="text-lg font-semibold text-slate-900 mb-4">Package Distribution</h2>
          {loading ? (
            <div className="space-y-2 animate-pulse">
              <div className="h-4 bg-slate-200 rounded w-1/3" />
              <div className="h-4 bg-slate-200 rounded w-2/3" />
            </div>
          ) : (
            <PackageBar dist={stats.package_distribution || []} />
          )}
        </section>

        {/* Platform health */}
        <section className="v3-card bg-white rounded-xl border border-slate-200 p-6 shadow-sm">
          <h2 className="text-lg font-semibold text-slate-900 mb-4">Platform Health</h2>
          {loading ? (
            <div className="space-y-2 animate-pulse">
              <div className="h-4 bg-slate-200 rounded w-3/4" />
              <div className="h-4 bg-slate-200 rounded w-1/2" />
            </div>
          ) : stats.health && Object.values(stats.health).some(Boolean) ? (
            <ul className="space-y-3 text-sm">
              {stats.health.open_support_tickets > 0 && (
                <li className="flex items-center justify-between">
                  <span className="flex items-center gap-2 text-slate-800"><TicketIcon className="w-4 h-4" /> Open support tickets</span>
                  <span className="font-medium text-slate-900">{stats.health.open_support_tickets}</span>
                </li>
              )}
              {stats.health.failed_logins_24h > 0 && (
                <li className="flex items-center justify-between">
                  <span className="flex items-center gap-2 text-slate-800"><ExclamationTriangleIcon className="w-4 h-4" /> Failed logins (24h)</span>
                  <span className="font-medium text-slate-900">{stats.health.failed_logins_24h}</span>
                </li>
              )}
              {stats.health.pending_mentor_approvals > 0 && (
                <li className="flex items-center justify-between">
                  <span className="flex items-center gap-2 text-slate-800"><UsersIcon className="w-4 h-4" /> Pending mentor approvals</span>
                  <span className="font-medium text-slate-900">{stats.health.pending_mentor_approvals}</span>
                </li>
              )}
              {stats.health.pending_deletion_requests > 0 && (
                <li className="flex items-center justify-between">
                  <span className="flex items-center gap-2 text-slate-800"><ArrowRightOnRectangleIcon className="w-4 h-4" /> Deletion requests</span>
                  <span className="font-medium text-slate-900">{stats.health.pending_deletion_requests}</span>
                </li>
              )}
            </ul>
          ) : (
            <div className="flex items-center gap-2 text-slate-800">
              <ShieldCheckIcon className="w-5 h-5" />
              <span>All systems operational.</span>
            </div>
          )}
        </section>

        {/* Recent tenants */}
        <section className="v3-card lg:col-span-3 bg-white rounded-xl border border-slate-200 p-6 shadow-sm">
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-lg font-semibold text-slate-900">Recent Institutions</h2>
            <Link to="/platform/tenants" className="text-sm font-medium text-slate-800 hover:underline">View all</Link>
          </div>
          {loading ? (
            <div className="space-y-2 animate-pulse">
              <div className="h-10 bg-slate-200 rounded" />
              <div className="h-10 bg-slate-200 rounded" />
              <div className="h-10 bg-slate-200 rounded" />
            </div>
          ) : stats.recent_tenants?.length > 0 ? (
            <div className="overflow-x-auto">
              <table className="w-full text-sm text-left">
                <thead>
                  <tr className="border-b border-slate-100 text-slate-800">
                    <th className="pb-2 font-medium">Institution</th>
                    <th className="pb-2 font-medium">Package</th>
                    <th className="pb-2 font-medium">Status</th>
                    <th className="pb-2 font-medium">Created</th>
                  </tr>
                </thead>
                <tbody>
                  {stats.recent_tenants.map((t) => (
                    <tr key={t.id} className="border-b border-slate-50 last:border-0">
                      <td className="py-3">
                        <Link to={`/platform/tenants/${t.id}`} className="font-medium text-slate-900 hover:text-slate-800">
                          {t.name}
                        </Link>
                        <div className="text-xs text-slate-800">{t.slug}</div>
                      </td>
                      <td className="py-3 capitalize">{t.plan}</td>
                      <td className="py-3">
                        <span className={`inline-flex px-2 py-1 rounded-full text-xs font-medium ${t.status === 'active' ? 'bg-slate-100 text-slate-800' : 'bg-slate-100 text-slate-800'}`}>
                          {t.status}
                        </span>
                      </td>
                      <td className="py-3 text-slate-800">
                        {t.created_at ? new Date(t.created_at).toLocaleDateString() : '—'}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <div className="text-center py-8 text-slate-800">
              <BuildingOffice2Icon className="w-12 h-12 mx-auto mb-3 text-slate-300" />
              <p className="font-medium text-slate-800">No tenants yet.</p>
              <p className="text-sm">Create your first tenant to get started.</p>
            </div>
          )}
        </section>
      </div>
    </div>
  );
}

StatCard.propTypes = {
  icon: PropTypes.elementType,
  label: PropTypes.string,
  value: PropTypes.oneOfType([PropTypes.string, PropTypes.number]),
  subtext: PropTypes.string,
  tone: PropTypes.string,
};

PackageBar.propTypes = {
  dist: PropTypes.arrayOf(
    PropTypes.shape({
      package_key: PropTypes.string,
      package_name: PropTypes.string,
      count: PropTypes.number,
    })
  ),
};

PlatformDashboard.propTypes = {};

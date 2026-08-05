import React, { useEffect, useState, useCallback } from 'react';
import PropTypes from 'prop-types';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  RocketLaunchIcon,
  HeartIcon,
  DocumentCheckIcon,
  CalendarIcon,
  ClipboardDocumentListIcon,
  ArrowRightIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

/**
 * Tenant360 — Unified tenant timeline view across IO/CSM/AM data.
 *
 * Eagle findings G3-G5 fix: No shared tenant timeline existed across roles.
 * IO sees onboarding, CSM sees health, AM sees renewals — no unified view.
 * This component aggregates all three data sources into a single timeline,
 * accessible from TenantDetailPage as a "360" tab.
 *
 * Route: /platform/tenants/:id (tab: 360)
 * Permission: platform.tenants.manage (or .io, .csm, .am)
 *
 * Created 2026-08-05: Eagle View Audit G3-G5 fix.
 */
export default function Tenant360({ tenantId }) {
  const [onboarding, setOnboarding] = useState(null);
  const [healthScores, setHealthScores] = useState([]);
  const [renewals, setRenewals] = useState([]);
  const [contracts, setContracts] = useState([]);
  const [qbrs, setQbrs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const fetch360 = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [onbRes, healthRes, renewRes, contractRes, qbrRes] = await Promise.all([
        supabase
          .from('onboarding_sessions')
          .select('id, status, current_step, started_at, completed_at, last_advanced_at')
          .eq('tenant_id', tenantId)
          .order('updated_at', { ascending: false })
          .limit(5),
        supabase
          .from('tenant_health_scores')
          .select('id, score, components, calculated_at')
          .eq('tenant_id', tenantId)
          .order('calculated_at', { ascending: false })
          .limit(10),
        supabase
          .from('renewal_cycles')
          .select('id, status, renewal_date, arr, notes')
          .eq('tenant_id', tenantId)
          .order('renewal_date', { ascending: false })
          .limit(10),
        supabase
          .from('contract_cycles')
          .select('id, status, start_date, end_date, arr, terms')
          .eq('tenant_id', tenantId)
          .order('end_date', { ascending: false })
          .limit(10),
        supabase
          .from('qbr_sessions')
          .select('id, status, scheduled_at, notes')
          .eq('tenant_id', tenantId)
          .order('scheduled_at', { ascending: false })
          .limit(10),
      ]);

      if (onbRes.error) throw onbRes.error;
      if (healthRes.error) throw healthRes.error;
      if (renewRes.error) throw renewRes.error;
      if (contractRes.error) throw contractRes.error;
      if (qbrRes.error) throw qbrRes.error;

      setOnboarding(onbRes.data?.[0] || null);
      setHealthScores(healthRes.data || []);
      setRenewals(renewRes.data || []);
      setContracts(contractRes.data || []);
      setQbrs(qbrRes.data || []);
    } catch (err) {
      logger.error('Tenant360 fetch error:', err);
      setError(err.message || 'Failed to load tenant 360 data');
    } finally {
      setLoading(false);
    }
  }, [tenantId]);

  useEffect(() => {
    fetch360();
  }, [fetch360]);

  if (loading) {
    return (
      <div className="space-y-3 animate-pulse" role="status" aria-live="polite">
        <div className="h-16 bg-gray-200 rounded w-full" />
        <div className="h-16 bg-gray-200 rounded w-full" />
        <div className="h-16 bg-gray-200 rounded w-full" />
      </div>
    );
  }

  if (error) {
    return (
      <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
        Could not load 360 view: {error}
        <button type="button" onClick={fetch360} className="ml-3 text-slate-700 hover:text-slate-900 font-medium">Retry</button>
      </div>
    );
  }

  const latestHealth = healthScores[0];
  const latestRenewal = renewals[0];
  const latestContract = contracts[0];
  const latestQbr = qbrs[0];

  return (
    <div className="space-y-6">
      {/* Lifecycle State (G6 fix) */}
      <div className="bg-white rounded-xl shadow-sm border border-slate-200 p-5">
        <h3 className="text-sm font-semibold text-gray-900 mb-3">Lifecycle State</h3>
        <div className="flex flex-wrap gap-2">
          <LifecycleStep
            label="Onboarding"
            status={onboarding?.status || 'not_started'}
            date={onboarding?.completed_at || onboarding?.started_at}
            icon={RocketLaunchIcon}
          />
          <LifecycleStep
            label="Health"
            status={latestHealth ? (latestHealth.score >= 70 ? 'healthy' : latestHealth.score < 50 ? 'at_risk' : 'watch') : 'not_started'}
            date={latestHealth?.calculated_at}
            icon={HeartIcon}
          />
          <LifecycleStep
            label="Renewal"
            status={latestRenewal?.status || 'not_started'}
            date={latestRenewal?.renewal_date}
            icon={DocumentCheckIcon}
          />
          <LifecycleStep
            label="Contract"
            status={latestContract?.status || 'not_started'}
            date={latestContract?.end_date}
            icon={CalendarIcon}
          />
        </div>
      </div>

      {/* Cross-role data sections */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        {/* IO: Onboarding */}
        <SectionCard title="Onboarding (IO)" icon={RocketLaunchIcon} link="/implementation">
          {onboarding ? (
            <div className="space-y-2 text-sm">
              <div className="flex justify-between">
                <span className="text-gray-800">Status:</span>
                <span className="font-medium text-gray-900">{onboarding.status}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-gray-800">Current Step:</span>
                <span className="font-medium text-gray-900">{onboarding.current_step}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-gray-800">Started:</span>
                <span className="font-medium text-gray-900">{onboarding.started_at ? dayjs(onboarding.started_at).fromNow() : '—'}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-gray-800">Completed:</span>
                <span className="font-medium text-gray-900">{onboarding.completed_at ? dayjs(onboarding.completed_at).fromNow() : '—'}</span>
              </div>
            </div>
          ) : (
            <p className="text-sm text-gray-800">No onboarding sessions recorded.</p>
          )}
        </SectionCard>

        {/* CSM: Health */}
        <SectionCard title="Health (CSM)" icon={HeartIcon} link="/customer-success/health">
          {latestHealth ? (
            <div className="space-y-2 text-sm">
              <div className="flex justify-between">
                <span className="text-gray-800">Score:</span>
                <span className={`font-bold ${latestHealth.score >= 70 ? 'text-green-600' : latestHealth.score < 50 ? 'text-red-600' : 'text-slate-700'}`}>
                  {latestHealth.score}
                </span>
              </div>
              <div className="flex justify-between">
                <span className="text-gray-800">Calculated:</span>
                <span className="font-medium text-gray-900">{dayjs(latestHealth.calculated_at).fromNow()}</span>
              </div>
              {latestHealth.components && (
                <div className="text-xs text-gray-800 mt-2">
                  Components: {Object.keys(latestHealth.components).join(', ')}
                </div>
              )}
            </div>
          ) : (
            <p className="text-sm text-gray-800">No health scores calculated yet.</p>
          )}
        </SectionCard>

        {/* AM: Renewals */}
        <SectionCard title="Renewals (AM)" icon={DocumentCheckIcon} link="/account-management/renewals">
          {latestRenewal ? (
            <div className="space-y-2 text-sm">
              <div className="flex justify-between">
                <span className="text-gray-800">Status:</span>
                <span className="font-medium text-gray-900">{latestRenewal.status}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-gray-800">Renewal Date:</span>
                <span className="font-medium text-gray-900">{latestRenewal.renewal_date ? dayjs(latestRenewal.renewal_date).format('MMM D, YYYY') : '—'}</span>
              </div>
              {latestRenewal.arr && (
                <div className="flex justify-between">
                  <span className="text-gray-800">ARR:</span>
                  <span className="font-medium text-gray-900">${Number(latestRenewal.arr).toLocaleString()}</span>
                </div>
              )}
            </div>
          ) : (
            <p className="text-sm text-gray-800">No renewal cycles recorded.</p>
          )}
        </SectionCard>

        {/* CSM: QBRs */}
        <SectionCard title="QBR Sessions (CSM)" icon={ClipboardDocumentListIcon} link="/customer-success/qbrs">
          {latestQbr ? (
            <div className="space-y-2 text-sm">
              <div className="flex justify-between">
                <span className="text-gray-800">Status:</span>
                <span className="font-medium text-gray-900">{latestQbr.status}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-gray-800">Scheduled:</span>
                <span className="font-medium text-gray-900">{latestQbr.scheduled_at ? dayjs(latestQbr.scheduled_at).format('MMM D, YYYY') : '—'}</span>
              </div>
            </div>
          ) : (
            <p className="text-sm text-gray-800">No QBR sessions scheduled.</p>
          )}
        </SectionCard>
      </div>
    </div>
  );
}

Tenant360.propTypes = {
  tenantId: PropTypes.string.isRequired,
};

function LifecycleStep({ label, status, date, icon: Icon }) {
  const isActive = status && status !== 'not_started';
  const colorClass = isActive
    ? status === 'completed' || status === 'renewed' || status === 'healthy'
      ? 'bg-green-100 text-green-800 border-green-200'
      : status === 'failed' || status === 'abandoned' || status === 'churned' || status === 'at_risk'
        ? 'bg-red-100 text-red-800 border-red-200'
        : 'bg-slate-100 text-slate-800 border-slate-200'
    : 'bg-gray-50 text-gray-400 border-gray-200';

  return (
    <div className={`inline-flex items-center gap-2 px-3 py-1.5 rounded-lg border text-xs font-medium ${colorClass}`}>
      <Icon className="w-4 h-4" />
      <span>{label}</span>
      <span className="text-[10px] opacity-75">{status === 'not_started' ? 'pending' : status}</span>
      {date && <span className="text-[10px] opacity-60">{dayjs(date).fromNow()}</span>}
    </div>
  );
}

function SectionCard({ title, icon: Icon, link, children }) {
  return (
    <div className="bg-white rounded-xl shadow-sm border border-slate-200 p-5">
      <div className="flex items-center justify-between mb-3">
        <div className="flex items-center gap-2">
          <Icon className="w-4 h-4 text-slate-600" />
          <h4 className="text-sm font-semibold text-gray-900">{title}</h4>
        </div>
        <Link to={link} className="text-xs text-slate-600 hover:text-slate-800 inline-flex items-center gap-1">
          View <ArrowRightIcon className="w-3 h-3" />
        </Link>
      </div>
      {children}
    </div>
  );
}

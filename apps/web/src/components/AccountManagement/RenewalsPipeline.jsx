/**
 * RenewalsPipeline.jsx
 *
 * Renewals pipeline view for CSM and AM roles.
 * Shows tenants with upcoming renewal dates and contract status.
 *
 * Route: /customer-success/renewals, /account-management/renewals
 * Permission: platform.tenants.manage
 *
 * FSRD Batch 3-4 — Built 2026-08-01.
 */

import React, { useState, useCallback } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  DocumentCheckIcon,
  ArrowLeftIcon,
  BuildingOffice2Icon,
  CalendarIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

export default function RenewalsPipeline() {
  const location = useLocation();
  const homePath = location.pathname.startsWith('/account-management') ? '/account-management' : '/customer-success';
  const [renewals, setRenewals] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const fetchRenewals = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const { data, error: fetchError } = await supabase
        .from('renewal_cycles')
        .select(`
          id, tenant_id, status, renewal_date, arr, notes, created_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('renewal_date', { ascending: true })
        .limit(50);

      if (fetchError) throw fetchError;
      setRenewals(data || []);
    } catch (err) {
      logger.error('RenewalsPipeline fetch error:', err);
      setError(err.message || 'Failed to load renewals data');
    } finally {
      setLoading(false);
    }
  }, []);

  React.useEffect(() => {
    fetchRenewals();
  }, [fetchRenewals]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <Link to={homePath} className="inline-flex items-center gap-1 text-sm text-gray-500 hover:text-gray-700">
          <ArrowLeftIcon className="w-4 h-4" />
          Dashboard
        </Link>
        <h1 className="text-xl font-semibold text-gray-900">Renewals Pipeline</h1>
      </div>

      {loading && (
        <div className="space-y-3 animate-pulse" role="status" aria-live="polite">
          <div className="h-16 bg-gray-200 rounded w-full" />
          <div className="h-16 bg-gray-200 rounded w-full" />
          <div className="h-16 bg-gray-200 rounded w-full" />
        </div>
      )}

      {error && (
        <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
          Could not load renewals: {error}
          <button type="button" onClick={fetchRenewals} className="ml-3 text-teal-600 hover:text-teal-800 font-medium">Retry</button>
        </div>
      )}

      {!loading && !error && renewals.length === 0 && (
        <div className="text-center py-12">
          <DocumentCheckIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">No renewals in pipeline</h3>
          <p className="mt-1 text-sm text-gray-500">Renewals will appear here as contract end dates approach.</p>
        </div>
      )}

      {!loading && !error && renewals.length > 0 && (
        <div className="space-y-3">
          {renewals.map((entry) => {
            const tenantName = entry.tenants?.name || 'Unknown Tenant';
            const statusColor = entry.status === 'renewed' ? 'bg-green-100 text-green-800'
              : entry.status === 'churned' ? 'bg-red-100 text-red-800'
              : entry.status === 'in_review' ? 'bg-amber-100 text-amber-800'
              : 'bg-blue-100 text-blue-800';
            return (
              <div key={entry.id} className="flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3">
                  <div className="p-2.5 rounded-lg bg-amber-50 text-amber-600">
                    <BuildingOffice2Icon className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="text-sm font-medium text-gray-900">{tenantName}</div>
                    <div className="text-xs text-gray-500 flex items-center gap-1">
                      <CalendarIcon className="w-3 h-3" />
                      {entry.renewal_date ? dayjs(entry.renewal_date).format('MMM D, YYYY') : 'No date set'}
                      {entry.arr && <span className="ml-2 font-medium text-gray-700">${Number(entry.arr).toLocaleString()}</span>}
                    </div>
                  </div>
                </div>
                <div className="flex items-center gap-3">
                  <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium ${statusColor}`}>
                    {entry.status}
                  </span>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}

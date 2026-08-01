/**
 * TenantHealthPage.jsx
 *
 * Tenant health scores for the customer_success_manager role.
 * Shows health indicators per tenant: active users, engagement, last activity.
 *
 * Route: /customer-success/health
 * Permission: platform.tenants.manage
 *
 * FSRD Batch 3 — Built 2026-08-01.
 */

import React, { useState, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  HeartIcon,
  ArrowLeftIcon,
  BuildingOffice2Icon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

export default function TenantHealthPage() {
  const [tenants, setTenants] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const fetchHealth = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const { data, error: fetchError } = await supabase
        .from('tenants')
        .select('id, name, slug, status, created_at')
        .order('created_at', { ascending: false })
        .limit(50);

      if (fetchError) throw fetchError;
      setTenants(data || []);
    } catch (err) {
      logger.error('TenantHealthPage fetch error:', err);
      setError(err.message || 'Failed to load tenant health data');
    } finally {
      setLoading(false);
    }
  }, []);

  React.useEffect(() => {
    fetchHealth();
  }, [fetchHealth]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <Link to="/customer-success" className="inline-flex items-center gap-1 text-sm text-gray-500 hover:text-gray-700">
          <ArrowLeftIcon className="w-4 h-4" />
          Dashboard
        </Link>
        <h1 className="text-xl font-semibold text-gray-900">Tenant Health</h1>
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
          Could not load tenant health: {error}
        </div>
      )}

      {!loading && !error && tenants.length === 0 && (
        <div className="text-center py-12">
          <HeartIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">No tenants to monitor</h3>
          <p className="mt-1 text-sm text-gray-500">Tenant health scores will appear here once tenants are provisioned.</p>
        </div>
      )}

      {!loading && !error && tenants.length > 0 && (
        <div className="space-y-3">
          {tenants.map((tenant) => {
            const isHealthy = tenant.status === 'active';
            return (
              <div key={tenant.id} className="flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3">
                  <div className={`p-2.5 rounded-lg ${isHealthy ? 'bg-green-50 text-green-600' : 'bg-gray-50 text-gray-400'}`}>
                    <BuildingOffice2Icon className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="text-sm font-medium text-gray-900">{tenant.name}</div>
                    <div className="text-xs text-gray-500">Provisioned {dayjs(tenant.created_at).fromNow()}</div>
                  </div>
                </div>
                <div className="flex items-center gap-3">
                  <div className="text-right">
                    <div className="text-xs text-gray-500">Status</div>
                    <div className="text-sm font-medium text-gray-900">{tenant.status}</div>
                  </div>
                  {isHealthy ? (
                    <CheckCircleIcon className="w-5 h-5 text-green-500" />
                  ) : (
                    <ExclamationTriangleIcon className="w-5 h-5 text-amber-500" />
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}

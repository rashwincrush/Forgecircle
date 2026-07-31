import React, { useEffect, useState, useCallback } from 'react';
import PropTypes from 'prop-types';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import {
  BuildingOffice2Icon,
  MagnifyingGlassIcon,
  PlusIcon,
  ChevronLeftIcon,
  ChevronRightIcon,
} from '@heroicons/react/24/outline';

const LIMIT = 25;

function useDebounce(value, delay) {
  const [debounced, setDebounced] = useState(value);
  useEffect(() => {
    const t = setTimeout(() => setDebounced(value), delay);
    return () => clearTimeout(t);
  }, [value, delay]);
  return debounced;
}

const TenantCard = React.memo(function TenantCard({ tenant }) {
  return (
    <Link
      to={`/platform/tenants/${tenant.id}`}
      className="flex items-center justify-between rounded-xl border border-slate-200 bg-white p-4 hover:border-blue-300 transition-colors"
    >
      <div className="flex items-center gap-4 min-w-0">
        <div
          className="w-10 h-10 rounded-lg shrink-0 flex items-center justify-center text-white"
          style={{ backgroundColor: tenant.primary_color || '#2563EB' }}
        >
          <BuildingOffice2Icon className="w-5 h-5" />
        </div>
        <div className="min-w-0">
          <div className="font-semibold text-slate-900 truncate">{tenant.name}</div>
          <div className="text-sm text-slate-500 truncate">{tenant.slug} · {tenant.base_package || '—'}</div>
        </div>
      </div>
      <div className="text-right text-sm shrink-0 ml-4">
        <div className="font-medium text-slate-900">{tenant.member_count ?? 0} members</div>
        <div className={`inline-flex px-2 py-0.5 rounded-full text-xs font-medium ${tenant.status === 'active' ? 'bg-emerald-50 text-emerald-700' : 'bg-slate-100 text-slate-600'}`}>
          {tenant.status}
        </div>
      </div>
    </Link>
  );
});

export default function TenantListPage() {
  const [query, setQuery] = useState('');
  const debouncedQuery = useDebounce(query, 300);
  const [tenants, setTenants] = useState([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const fetch = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const { data, error } = await supabase.rpc('get_tenants_list', {
        p_query: debouncedQuery || null,
        p_limit: LIMIT,
        p_offset: offset,
      });
      if (error) throw error;
      setTotal(data?.total || 0);
      setTenants(data?.items || []);
    } catch (err) {
      logger.error('TenantListPage fetch failed', err);
      setError('Failed to load tenants.');
      toast.error('Failed to load tenants.');
    } finally {
      setLoading(false);
    }
  }, [debouncedQuery, offset]);

  useEffect(() => {
    fetch();
  }, [fetch]);

  const totalPages = Math.ceil(total / LIMIT);
  const currentPage = Math.floor(offset / LIMIT) + 1;

  return (
    <div className="min-h-screen bg-slate-50 p-6 md:p-8">
      <div className="max-w-5xl mx-auto">
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
          <div>
            <h1 className="text-2xl font-semibold text-slate-900">Tenants</h1>
            <p className="text-slate-500 mt-1">{total} total</p>
          </div>
          <Link
            to="/platform/tenants/new"
            className="v3-btn-primary inline-flex items-center justify-center gap-2"
          >
            <PlusIcon className="w-5 h-5" /> Create Tenant
          </Link>
        </div>

        <div className="relative mb-6">
          <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-slate-400" aria-hidden="true" />
          <label htmlFor="tenant-search" className="sr-only">Search tenants by name or slug</label>
          <input
            id="tenant-search"
            type="text"
            value={query}
            onChange={(e) => { setQuery(e.target.value); setOffset(0); }}
            placeholder="Search by name or slug"
            aria-label="Search tenants by name or slug"
            className="w-full rounded-lg border border-slate-300 pl-10 pr-4 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-200 focus:border-blue-500"
          />
        </div>

        {error && !loading && (
          <div className="text-center py-12">
            <p className="text-red-600 mb-4">{error}</p>
            <button onClick={() => window.location.reload()} className="v3-btn-primary">Retry</button>
          </div>
        )}

        {loading ? (
          <div className="space-y-3 animate-pulse">
            <div className="h-20 bg-slate-200 rounded-xl" />
            <div className="h-20 bg-slate-200 rounded-xl" />
            <div className="h-20 bg-slate-200 rounded-xl" />
          </div>
        ) : tenants.length === 0 ? (
          <div className="text-center py-16 bg-white rounded-xl border border-slate-200">
            <BuildingOffice2Icon className="w-12 h-12 mx-auto mb-3 text-slate-300" />
            <p className="font-medium text-slate-700">No tenants found.</p>
            <p className="text-sm text-slate-500">Create one to get started.</p>
          </div>
        ) : (
          <div className="space-y-3">
            {tenants.map((t) => <TenantCard key={t.id} tenant={t} />)}
          </div>
        )}

        {totalPages > 1 && (
          <div className="mt-6 flex items-center justify-between">
            <button
              onClick={() => setOffset((o) => Math.max(0, o - LIMIT))}
              disabled={offset === 0}
              className="inline-flex items-center gap-1 px-3 py-2 rounded-lg border border-slate-300 text-sm font-medium text-slate-700 hover:bg-white disabled:opacity-50"
            >
              <ChevronLeftIcon className="w-4 h-4" /> Previous
            </button>
            <span className="text-sm text-slate-500">
              Page {currentPage} of {totalPages}
            </span>
            <button
              onClick={() => setOffset((o) => o + LIMIT)}
              disabled={offset + LIMIT >= total}
              className="inline-flex items-center gap-1 px-3 py-2 rounded-lg border border-slate-300 text-sm font-medium text-slate-700 hover:bg-white disabled:opacity-50"
            >
              Next <ChevronRightIcon className="w-4 h-4" />
            </button>
          </div>
        )}
      </div>
    </div>
  );
}

TenantCard.propTypes = {
  tenant: PropTypes.object,
};

TenantListPage.propTypes = {};

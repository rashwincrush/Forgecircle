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
          style={{ backgroundColor: tenant.primary_color || 'var(--fc-primary)' }}
        >
          <BuildingOffice2Icon className="w-5 h-5" />
        </div>
        <div className="min-w-0">
          <div className="font-semibold text-slate-900 truncate">{tenant.name}</div>
          <div className="text-sm text-slate-800 truncate">{tenant.slug} · {tenant.base_package || '—'}</div>
        </div>
      </div>
      <div className="text-right text-sm shrink-0 ml-4">
        <div className="font-medium text-slate-900">{tenant.member_count ?? 0} members</div>
        <div className={`inline-flex px-2 py-0.5 rounded-full text-xs font-medium ${tenant.status === 'active' ? 'bg-slate-100 text-slate-800' : 'bg-slate-100 text-slate-800'}`}>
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
            <h1 className="text-2xl font-semibold text-slate-900">Institutions</h1>
            <p className="text-slate-800 mt-1">{total} total</p>
          </div>
          <Link
            to="/platform/tenants/new"
            className="v3-btn-primary inline-flex items-center justify-center gap-2"
          >
            <PlusIcon className="w-5 h-5" /> Create Institution
          </Link>
        </div>

        <div className="relative mb-6">
          <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-slate-400" aria-hidden="true" />
          <label htmlFor="tenant-search" className="sr-only">Search institutions by name or slug</label>
          <input
            id="tenant-search"
            type="text"
            value={query}
            onChange={(e) => { setQuery(e.target.value); setOffset(0); }}
            placeholder="Search by name or slug"
            aria-label="Search tenants by name or slug"
            className="w-full rounded-lg border border-slate-300 pl-10 pr-4 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-200 focus:border-slate-700"
          />
        </div>

        {error && !loading && (
          <div className="text-center py-12">
            <p className="text-slate-800 mb-4">{error}</p>
            <button onClick={() => window.location.reload()} className="v3-btn-primary">Retry</button>
          </div>
        )}

        {loading ? (
          <div className="flex items-center justify-center py-12" role="status" aria-live="polite">
            <div className="spinner spinner-lg" aria-hidden="true" />
            <span className="sr-only">Loading tenants...</span>
          </div>
        ) : tenants.length === 0 ? (
          <div className="empty-state py-16" role="status">
            <BuildingOffice2Icon className="empty-state-icon mx-auto" aria-hidden="true" />
            <h3 className="empty-state-title">No tenants found</h3>
            <p className="empty-state-description">Create one to get started.</p>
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
              className="inline-flex items-center gap-1 px-3 py-2 rounded-lg border border-slate-300 text-sm font-medium text-slate-800 hover:bg-white disabled:opacity-50"
            >
              <ChevronLeftIcon className="w-4 h-4" /> Previous
            </button>
            <span className="text-sm text-slate-800">
              Page {currentPage} of {totalPages}
            </span>
            <button
              onClick={() => setOffset((o) => o + LIMIT)}
              disabled={offset + LIMIT >= total}
              className="inline-flex items-center gap-1 px-3 py-2 rounded-lg border border-slate-300 text-sm font-medium text-slate-800 hover:bg-white disabled:opacity-50"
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

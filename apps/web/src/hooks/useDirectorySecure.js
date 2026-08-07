import { useCallback, useEffect, useRef, useState } from 'react';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { withRetry, withTimeout } from '../utils/withRetry';

// Hook for loading directory profiles via the secure backend RPC.
// This is the only legal data source for directory listings going forward.
// Supports server-side sorting via sortBy (e.g. 'full_name,asc', 'full_name,desc',
// 'graduation_year,desc', 'graduation_year,asc').
export default function useDirectorySecure({
  search = '',
  page = 1,
  pageSize = 24,
  sortBy = 'full_name,asc',
  filters = {},
} = {}) {
  const [data, setData] = useState([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [totalCount, setTotalCount] = useState(0);

  const isMountedRef = useRef(true);

  useEffect(() => {
    isMountedRef.current = true;
    return () => {
      isMountedRef.current = false;
    };
  }, []);

  const load = useCallback(async ({ searchArg, pageArg, pageSizeArg, sortByArg, filtersArg } = {}) => {
    const effectiveSearch = typeof searchArg === 'string' ? searchArg : search;
    const effectivePage = typeof pageArg === 'number' ? pageArg : page;
    const effectivePageSize = typeof pageSizeArg === 'number' ? pageSizeArg : pageSize;
    const effectiveSort = typeof sortByArg === 'string' ? sortByArg : sortBy;
    const effectiveFilters = filtersArg || filters;

    setLoading(true);
    setError(null);

    // Backend text search is enabled: DirectoryPage passes the free-text query here.
    // We still keep a small client-side safety net, but p_search is the primary filter.
    const trimmedSearch = (effectiveSearch || '').trim();
    const p_search = trimmedSearch.length ? trimmedSearch : null;
    const p_limit = effectivePageSize;
    const p_offset = (effectivePage - 1) * effectivePageSize;

    // Derive sort fields for the backend RPC from sortBy.
    // UI uses values like 'full_name,asc', 'graduation_year,desc', or 'company,asc'.
    const [field, dir] = (effectiveSort || 'full_name,asc').split(',');
    const p_sort_field = field === 'graduation_year' ? 'graduation_year' : field === 'company' ? 'company' : 'name';
    const p_sort_dir = (dir || 'asc').toLowerCase() === 'desc' ? 'desc' : 'asc';

    const p_batch_years = (effectiveFilters.batchYears || []).length
      ? effectiveFilters.batchYears.map((y) => Number(y)).filter(Boolean)
      : null;
    const p_locations = (effectiveFilters.locations || []).length ? effectiveFilters.locations : null;
    const p_departments = (effectiveFilters.departments || []).length ? effectiveFilters.departments : null;
    const p_degrees = (effectiveFilters.degrees || []).length ? effectiveFilters.degrees : null;
    const p_mentors_only = !!effectiveFilters.mentorsOnly;
    const p_connection_state = effectiveFilters.connectionState || null;

    try {
      let rows;

      const { data, error } = await withRetry(
        () => withTimeout(
          supabase.rpc('get_directory_profiles_secure', {
            p_search,
            p_limit,
            p_offset,
            p_sort_field,
            p_sort_dir,
            p_batch_years,
            p_locations,
            p_departments,
            p_degrees,
            p_mentors_only,
            p_connection_state,
          }),
          25000
        ),
        { maxRetries: 3, delayMs: 800 }
      );

      if (error) {
        throw error;
      }
      rows = data;

      const arr = Array.isArray(rows) ? rows : rows ? [rows] : [];
      const hasTotal = arr.length > 0 && typeof arr[0]?.total_count === 'number';
      if (!isMountedRef.current) return;
      setData(arr);
      setTotalCount(hasTotal ? arr[0].total_count : 0);
    } catch (e) {
      logger.error('get_directory_profiles_secure failed', e);
      if (isMountedRef.current) {
        setError(e);
        setData([]);
        setTotalCount(0);
      }
    } finally {
      if (isMountedRef.current) {
        setLoading(false);
      }
    }
  }, [search, page, pageSize, sortBy, filters]);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      await load();
      if (cancelled) return;
    })();
    return () => {
      cancelled = true;
    };
  }, [load]);

  const refresh = useCallback(() => {
    return load();
  }, [load]);

  return { data, totalCount, loading, error, refresh };
}

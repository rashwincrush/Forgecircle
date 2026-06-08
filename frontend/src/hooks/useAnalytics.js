import { useState, useEffect, useCallback } from 'react';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

const CACHE_DURATION = 5 * 60 * 1000; // 5 minutes

/**
 * Custom hook to fetch admin dashboard metrics
 * Caches results for 5 minutes to avoid excessive RPC calls
 * Provides loading, error, and data states
 */
export const useAnalytics = () => {
  const [metrics, setMetrics] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [lastFetched, setLastFetched] = useState(null);

  const fetchMetrics = useCallback(async (forceRefresh = false) => {
    // Return cached data if still valid and not forcing refresh
    if (!forceRefresh && metrics && lastFetched) {
      const now = Date.now();
      if (now - lastFetched < CACHE_DURATION) {
        return metrics;
      }
    }

    try {
      setLoading(true);
      setError(null);

      const { data, error: rpcError } = await supabase.rpc('get_admin_dashboard_metrics');

      if (rpcError) {
        throw rpcError;
      }

      setMetrics(data);
      setLastFetched(Date.now());
      return data;
    } catch (err) {
      logger.error('Error fetching analytics metrics:', err);
      setError(err.message || 'Failed to fetch analytics data');
      return null;
    } finally {
      setLoading(false);
    }
  }, [metrics, lastFetched]);

  useEffect(() => {
    fetchMetrics();
  }, [fetchMetrics]);

  const refetch = () => fetchMetrics(true);

  return {
    metrics,
    loading,
    error,
    refetch,
    // Convenience getters for individual metrics
    activeUsers: metrics?.active_users,
    jobsPosted: metrics?.jobs_posted,
    applications30d: metrics?.applications_30d,
    eventsPublished: metrics?.events_published,
    groupsPublic: metrics?.groups_public,
    mentorshipsActive: metrics?.mentorships_active,
    userApprovalsPending: metrics?.user_approvals_pending,
  };
};

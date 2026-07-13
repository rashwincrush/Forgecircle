import { useState, useEffect } from 'react';
import { supabase } from '../utils/supabase';

/**
 * Fetches public platform stats for the landing page hero stats row.
 * Falls back to display values if DB counts are zero (e.g. demo/staging).
 */
export default function usePublicStats() {
  const [stats, setStats] = useState({ alumni: null, jobs: null, events: null });
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let cancelled = false;

    Promise.all([
      supabase
        .from('jobs')
        .select('id', { count: 'exact', head: true })
        .eq('is_active', true),
      supabase
        .from('events')
        .select('id', { count: 'exact', head: true }),
    ]).then(([jobsRes, eventsRes]) => {
      if (cancelled) return;
      setStats({
        alumni: null,
        jobs: jobsRes.count ?? 0,
        events: eventsRes.count ?? 0,
      });
      setLoading(false);
    }).catch(() => {
      if (!cancelled) setLoading(false);
    });

    return () => { cancelled = true; };
  }, []);

  return { stats, loading };
}

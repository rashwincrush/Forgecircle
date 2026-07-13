import { useState, useEffect } from 'react';
import { supabase } from '../utils/supabase';

/**
 * Fetches the latest active jobs for the public landing page (no auth required).
 * RLS on jobs table must allow anon reads for is_active = true rows.
 */
export default function usePublicJobs({ limit = 3 } = {}) {
  const [jobs, setJobs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    supabase
      .from('jobs')
      .select('id, title, company_name, location, job_type, created_at, description')
      .eq('is_active', true)
      .order('created_at', { ascending: false })
      .limit(limit)
      .then(({ data, error: err }) => {
        if (cancelled) return;
        if (err) { setError(err); setLoading(false); return; }
        setJobs(data || []);
        setLoading(false);
      });
    return () => { cancelled = true; };
  }, [limit]);

  return { jobs, loading, error };
}

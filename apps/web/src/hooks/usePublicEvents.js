import { useState, useEffect } from 'react';
import { supabase } from '../utils/supabase';

/**
 * Fetches upcoming events for the public landing page (no auth required).
 * Filters to start_date >= today so no past-dated events ever show.
 * RLS policy events_select_public_anon ensures only approved/published/public
 * events are returned for anonymous users.
 */
export default function usePublicEvents({ limit = 3 } = {}) {
  const [events, setEvents] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    const today = new Date().toISOString();
    supabase
      .from('events')
      .select('id, title, description, start_date, location, max_attendees')
      .gte('start_date', today)
      .order('start_date', { ascending: true })
      .limit(limit)
      .then(({ data, error: err }) => {
        if (cancelled) return;
        if (err) { setError(err); setLoading(false); return; }
        setEvents(data || []);
        setLoading(false);
      });
    return () => { cancelled = true; };
  }, [limit]);

  return { events, loading, error };
}

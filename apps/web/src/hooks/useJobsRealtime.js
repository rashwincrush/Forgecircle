import { useEffect, useRef } from 'react';
import { supabase } from '../utils/supabase';

export default function useJobsRealtime({ userId, tenantId, onJobs, onBookmarks }) {
  const channelRef = useRef(null);

  useEffect(() => {
    if (channelRef.current) return; // prevent StrictMode double-subscribe

    const channel = supabase.channel(`jobs-feed-${userId || 'anon'}`, {
      config: { private: true },
    });

    channel
      .on(
        'postgres_changes',
        // P1-SEC: Filter to tenant-specific INSERT events to prevent cross-tenant data exposure.
        // RLS enforces row visibility server-side, but the tenant filter reduces unnecessary
        // traffic and provides defense-in-depth against RLS gaps.
        {
          event: 'INSERT',
          schema: 'public',
          table: 'jobs',
          filter: tenantId ? `tenant_id=eq.${tenantId}` : undefined,
        },
        onJobs
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'job_bookmarks', filter: userId ? `user_id=eq.${userId}` : undefined },
        onBookmarks
      )
      .subscribe(); // subscribe exactly once

    channelRef.current = channel;

    return () => {
      if (channelRef.current) {
        supabase.removeChannel(channelRef.current);
        channelRef.current = null;
      }
    };
  }, [userId, tenantId, onJobs, onBookmarks]); // DO NOT depend on filters/sort/view
}

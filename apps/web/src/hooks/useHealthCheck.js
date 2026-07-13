import { useState, useEffect, useCallback } from 'react';
import { supabase } from '../utils/supabase';

export function useHealthCheck(intervalMs = 30000) {
  const [health, setHealth] = useState({ status: 'unknown', lastChecked: null, latencyMs: null });

  const check = useCallback(async () => {
    const start = Date.now();
    try {
      const { error } = await supabase.from('profiles').select('id').limit(1).maybeSingle();
      const latencyMs = Date.now() - start;
      setHealth({ status: error ? 'degraded' : 'ok', lastChecked: new Date().toISOString(), latencyMs });
    } catch {
      setHealth({ status: 'error', lastChecked: new Date().toISOString(), latencyMs: null });
    }
  }, []);

  useEffect(() => {
    check();
    const timer = setInterval(check, intervalMs);
    return () => clearInterval(timer);
  }, [check, intervalMs]);

  return health;
}

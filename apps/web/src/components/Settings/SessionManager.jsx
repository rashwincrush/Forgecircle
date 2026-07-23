import React, { useState, useEffect, useCallback } from 'react';
import { supabase } from '../../utils/supabase';
import toast from 'react-hot-toast';
import logger from '../../utils/logger';
import {
  MonitorIcon,
  SmartphoneIcon,
  TrashIcon,
  ClockIcon,
} from 'lucide-react';

/**
 * SessionManager — Displays active sessions and allows users to revoke them.
 * Uses the user_sessions table and get_user_sessions/revoke_user_session RPCs.
 *
 * P2-SEC: Concurrent session tracking and management UI.
 */
export default function SessionManager() {
  const [sessions, setSessions] = useState([]);
  const [loading, setLoading] = useState(true);
  const [revoking, setRevoking] = useState(null);

  const loadSessions = useCallback(async () => {
    setLoading(true);
    try {
      const { data, error } = await supabase.rpc('get_user_sessions');
      if (error) throw error;
      setSessions(data || []);
    } catch (err) {
      logger.error('Error loading sessions:', err);
      toast.error('Failed to load active sessions.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadSessions();
  }, [loadSessions]);

  const handleRevoke = async (sessionId) => {
    setRevoking(sessionId);
    try {
      const { error } = await supabase.rpc('revoke_user_session', {
        p_session_id: sessionId,
      });
      if (error) throw error;
      toast.success('Session revoked successfully.');
      await loadSessions();
    } catch (err) {
      logger.error('Error revoking session:', err);
      toast.error('Failed to revoke session.');
    } finally {
      setRevoking(null);
    }
  };

  const formatRelativeTime = (timestamp) => {
    const now = Date.now();
    const then = new Date(timestamp).getTime();
    const diffMs = now - then;
    const diffMin = Math.floor(diffMs / 60000);
    const diffHr = Math.floor(diffMin / 60);
    const diffDay = Math.floor(diffHr / 24);

    if (diffMin < 1) return 'Just now';
    if (diffMin < 60) return `${diffMin} minute${diffMin > 1 ? 's' : ''} ago`;
    if (diffHr < 24) return `${diffHr} hour${diffHr > 1 ? 's' : ''} ago`;
    return `${diffDay} day${diffDay > 1 ? 's' : ''} ago`;
  };

  const getDeviceIcon = (deviceInfo) => {
    if (!deviceInfo) return <MonitorIcon className="w-5 h-5" />;
    const info = deviceInfo.toLowerCase();
    if (info.includes('mobile') || info.includes('android') || info.includes('iphone')) {
      return <SmartphoneIcon className="w-5 h-5" />;
    }
    return <MonitorIcon className="w-5 h-5" />;
  };

  if (loading) {
    return (
      <div className="flex justify-center items-center py-10">
        <div className="animate-spin rounded-full h-8 w-8 border-t-2 border-b-2 border-[var(--fc-primary)]" />
      </div>
    );
  }

  return (
    <div className="bg-[var(--fc-surface)] p-6 rounded-lg shadow-md border border-[var(--fc-border)]">
      <h3 className="text-lg font-semibold text-[var(--fc-text-body)] mb-2">
        Active Sessions
      </h3>
      <p className="text-sm text-[var(--fc-text-muted)] mb-4">
        These are the devices currently signed into your account. You can have up to 5
        concurrent sessions. If you see an unfamiliar session, revoke it immediately and
        change your password.
      </p>

      {sessions.length === 0 ? (
        <p className="text-[var(--fc-text-muted)] text-center py-4">
          No active sessions found.
        </p>
      ) : (
        <ul className="divide-y divide-[var(--fc-border)]">
          {sessions.map((session) => (
            <li key={session.id} className="py-4">
              <div className="flex items-center justify-between">
                <div className="flex items-center space-x-3">
                  <div className="flex-shrink-0 text-[var(--fc-text-muted)]">
                    {getDeviceIcon(session.device_info)}
                  </div>
                  <div>
                    <p className="font-medium text-[var(--fc-text-heading)]">
                      {session.device_info || 'Unknown device'}
                    </p>
                    <p className="text-sm text-[var(--fc-text-muted)] flex items-center mt-1">
                      <ClockIcon className="w-3 h-3 mr-1" />
                      Last active: {formatRelativeTime(session.last_active_at)}
                      {session.ip_address && ` · ${session.ip_address}`}
                    </p>
                  </div>
                </div>
                <button
                  onClick={() => handleRevoke(session.id)}
                  disabled={revoking === session.id}
                  className="inline-flex items-center px-3 py-1.5 border text-sm font-medium rounded-md border-[var(--fc-error)] text-[var(--fc-error-text)] bg-[var(--fc-surface)] hover:bg-[var(--fc-error-soft)] disabled:opacity-50"
                >
                  <TrashIcon className="w-4 h-4 mr-1" />
                  {revoking === session.id ? 'Revoking...' : 'Revoke'}
                </button>
              </div>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

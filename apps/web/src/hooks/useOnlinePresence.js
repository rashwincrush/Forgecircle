/**
 * Online presence hook for showing user status in conversations
 * Uses Supabase Broadcast for lightweight status updates
 */

import { useState, useEffect, useRef, useCallback } from 'react';
import { supabase } from '../utils/supabase';

const PRESENCE_TIMEOUT_MS = 60000; // 1 minute

export function useOnlinePresence(userId) {
  const [isOnline, setIsOnline] = useState(false);
  const channelRef = useRef(null);
  const timeoutRef = useRef(null);

  useEffect(() => {
    if (!userId) {
      setIsOnline(false);
      return;
    }

    const channel = supabase.channel(`presence:${userId}`, {
      config: { private: true },
    });
    channelRef.current = channel;

    channel
      .on('broadcast', { event: 'presence' }, (payload) => {
        const { status } = payload.payload || {};
        if (status === 'online') {
          setIsOnline(true);
          if (timeoutRef.current) clearTimeout(timeoutRef.current);
          timeoutRef.current = setTimeout(() => {
            setIsOnline(false);
          }, PRESENCE_TIMEOUT_MS);
        }
      })
      .subscribe();

    return () => {
      channel.unsubscribe();
      if (timeoutRef.current) clearTimeout(timeoutRef.current);
    };
  }, [userId]);

  return isOnline;
}

/**
 * Hook to broadcast own online status periodically
 */
export function useBroadcastPresence(currentUserId) {
  const intervalRef = useRef(null);

  const broadcast = useCallback(() => {
    if (!currentUserId) return;
    const channel = supabase.channel(`presence:${currentUserId}`, {
      config: { private: true },
    });
    channel.subscribe((status) => {
      if (status === 'SUBSCRIBED') {
        channel.send({
          type: 'broadcast',
          event: 'presence',
          payload: { user_id: currentUserId, status: 'online' },
        });
      }
    });
  }, [currentUserId]);

  useEffect(() => {
    if (!currentUserId) return;
    broadcast();
    intervalRef.current = setInterval(broadcast, 30000); // Every 30s
    return () => {
      if (intervalRef.current) clearInterval(intervalRef.current);
    };
  }, [broadcast, currentUserId]);
}

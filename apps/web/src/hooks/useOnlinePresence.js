/**
 * Online presence hook for showing user status in conversations
 * Uses Supabase Broadcast for lightweight status updates
 */

import { useState, useEffect, useRef } from 'react';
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
 * Creates the channel ONCE and only re-sends the broadcast message on interval
 * to avoid connection flooding (fixes HIGH-3 from realtime audit).
 */
export function useBroadcastPresence(currentUserId) {
  const channelRef = useRef(null);
  const intervalRef = useRef(null);

  useEffect(() => {
    if (!currentUserId) return;

    // Create channel once, reuse for all broadcasts
    const channel = supabase.channel(`presence:${currentUserId}`, {
      config: { private: true },
    });
    channelRef.current = channel;

    const sendPresence = () => {
      channel.send({
        type: 'broadcast',
        event: 'presence',
        payload: { user_id: currentUserId, status: 'online' },
      });
    };

    channel.subscribe((status) => {
      if (status === 'SUBSCRIBED') {
        sendPresence();
        // Send periodic broadcasts on the SAME channel, not new connections
        intervalRef.current = setInterval(sendPresence, 30000);
      }
    });

    return () => {
      if (intervalRef.current) clearInterval(intervalRef.current);
      if (channelRef.current) {
        channelRef.current.unsubscribe();
        channelRef.current = null;
      }
    };
  }, [currentUserId]);
}

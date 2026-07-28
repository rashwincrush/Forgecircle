import { supabase } from '../utils/supabase';

export { onPostgresChangesOnce, getOrCreateChannel, ensureChannelSubscribed } from '../utils/supabase';

export function createRealtimeChannel(name) {
  return supabase.channel(name);
}

export function subscribeToConnections(userId, handler) {
  const channel = createRealtimeChannel(`connections:${userId}:${Date.now()}`)
    .on('postgres_changes', { event: '*', schema: 'public', table: 'connections' }, handler)
    .subscribe();
  return channel;
}

export function removeRealtimeChannel(channel) {
  return supabase.removeChannel(channel);
}

export function subscribeEventAttendeeRsvp(eventId, userId, onChange) {
  const channel = createRealtimeChannel(`event_attendees:${eventId}:${userId}`)
    .on('postgres_changes', {
      event: '*',
      schema: 'public',
      table: 'event_attendees',
      filter: `event_id=eq.${eventId}`,
    }, onChange)
    .subscribe();
  return channel;
}

export function subscribeEventAttendeeUpdates(eventId, onChange) {
  const channel = createRealtimeChannel(`event-attendees-${eventId}`)
    .on('postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'event_attendees',
        filter: `event_id=eq.${eventId}`,
      },
      onChange
    )
    .subscribe();
  return channel;
}

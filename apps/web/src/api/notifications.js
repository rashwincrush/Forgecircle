import { supabase } from '../utils/supabase';

export async function getUnreadNotificationsCountByType(typeFilter = '') {
  const { data, error } = await supabase.rpc('get_unread_notifications_count_by_type', { type_filter: typeFilter });
  if (error) throw error;
  return data;
}

export async function getNotificationsForUser(userId, scopeFilter, limit = 20) {
  const { data, error } = await supabase
    .from('notifications')
    .select('id, user_id, type, title, body, is_read, created_at, action_url')
    .or(scopeFilter)
    .order('created_at', { ascending: false })
    .limit(limit);
  if (error) throw error;
  return data || [];
}

export async function markNotificationRead(notificationId) {
  const { error } = await supabase.rpc('mark_notification_read', { p_notification_id: notificationId });
  if (error) throw error;
}

export async function insertNotification(notification) {
  const { error } = await supabase.from('notifications').insert(notification);
  if (error) throw error;
}

export async function markAllNotificationsRead() {
  const { error } = await supabase.rpc('mark_all_notifications_read');
  if (error) throw error;
}

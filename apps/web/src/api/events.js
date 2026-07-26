/**
 * events.js — Event API helpers (TS-EVT-08: event_groups linking)
 *
 * Provides functions to link/unlink groups to events and fetch linked/available
 * groups. Uses the event_groups table via Supabase.
 * FADOS V4
 */

import { supabase } from '../utils/supabase';
import { withErrorHandler } from './apiHelpers';

/**
 * Link a group to an event (event_groups junction table).
 * @param {string} eventId - Event ID
 * @param {string} groupId - Group ID to link
 * @returns {Promise<{ data: object|null, error: object|null }>}
 */
export const linkGroupToEvent = withErrorHandler(async (eventId, groupId) => {
  if (!eventId) throw new Error('eventId required');
  if (!groupId) throw new Error('groupId required');

  const { data: userData } = await supabase.auth.getUser();
  const createdBy = userData?.user?.id || null;

  const { data, error } = await supabase
    .from('event_groups')
    .insert({
      event_id: eventId,
      group_id: groupId,
      created_by: createdBy,
    })
    .select('id, event_id, group_id, created_at')
    .single();
  if (error) throw error;
  return data;
});

/**
 * Unlink a group from an event.
 * @param {string} eventId - Event ID
 * @param {string} groupId - Group ID to unlink
 * @returns {Promise<{ data: null, error: object|null }>}
 */
export const unlinkGroupFromEvent = withErrorHandler(async (eventId, groupId) => {
  if (!eventId) throw new Error('eventId required');
  if (!groupId) throw new Error('groupId required');

  const { error } = await supabase
    .from('event_groups')
    .delete()
    .eq('event_id', eventId)
    .eq('group_id', groupId);
  if (error) throw error;
  return null;
});

/**
 * Fetch all groups currently linked to an event, with member counts.
 * @param {string} eventId - Event ID
 * @returns {Promise<Array<{ id, event_id, group_id, created_at, group: { id, name, description, is_private, group_avatar_url } }>>}
 */
export const getEventGroups = withErrorHandler(async (eventId) => {
  if (!eventId) throw new Error('eventId required');

  const { data, error } = await supabase
    .schema('forge')
    .from('event_groups')
    .select(`
      id, event_id, group_id, created_at,
      group:group_id ( id, name, description, is_private, group_avatar_url, created_by )
    `)
    .eq('event_id', eventId)
    .order('created_at', { ascending: false });
  if (error) throw error;

  // Fetch member counts for each linked group
  const groups = data || [];
  if (groups.length > 0) {
    const groupIds = groups.map((g) => g.group_id).filter(Boolean);
    const { data: counts, error: countErr } = await supabase
      .schema('forge')
      .from('group_memberships')
      .select('group_id')
      .in('group_id', groupIds)
      .eq('status', 'approved');
    if (!countErr && counts) {
      const countMap = counts.reduce((acc, row) => {
        acc[row.group_id] = (acc[row.group_id] || 0) + 1;
        return acc;
      }, {});
      groups.forEach((g) => {
        g.memberCount = countMap[g.group_id] || 0;
      });
    } else {
      groups.forEach((g) => { g.memberCount = 0; });
    }
  }

  return groups;
});

/**
 * Fetch groups available to link to an event (groups visible to the current
 * user that are not already linked to this event).
 * @param {string} eventId - Event ID
 * @returns {Promise<Array<{ id, name, description, is_private, group_avatar_url, memberCount }>>}
 */
export const getAvailableGroupsForEvent = withErrorHandler(async (eventId) => {
  if (!eventId) throw new Error('eventId required');

  // Fetch groups visible to the current user via RLS (limit to prevent unbounded fetch)
  const { data: groups, error: groupsErr } = await supabase
    .schema('forge')
    .from('groups')
    .select('id, name, description, is_private, group_avatar_url, created_by')
    .order('name', { ascending: true })
    .limit(100);
  if (groupsErr) throw groupsErr;

  // Fetch already-linked group IDs for this event
  const { data: linked, error: linkedErr } = await supabase
    .schema('forge')
    .from('event_groups')
    .select('group_id')
    .eq('event_id', eventId);
  if (linkedErr) throw linkedErr;

  const linkedIds = new Set((linked || []).map((l) => l.group_id));
  const available = (groups || []).filter((g) => !linkedIds.has(g.id));

  // Fetch member counts for available groups
  if (available.length > 0) {
    const groupIds = available.map((g) => g.id);
    const { data: counts, error: countErr } = await supabase
      .schema('forge')
      .from('group_memberships')
      .select('group_id')
      .in('group_id', groupIds)
      .eq('status', 'approved');
    if (!countErr && counts) {
      const countMap = counts.reduce((acc, row) => {
        acc[row.group_id] = (acc[row.group_id] || 0) + 1;
        return acc;
      }, {});
      available.forEach((g) => {
        g.memberCount = countMap[g.id] || 0;
      });
    } else {
      available.forEach((g) => { g.memberCount = 0; });
    }
  }

  return available;
});

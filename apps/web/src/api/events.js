import { supabase } from '../utils/supabase';

export async function getEventTitle(eventId) {
  const { data, error } = await supabase.from('events').select('title').eq('id', eventId).single();
  if (error) throw error;
  return data;
}

export async function getEventFeedback(eventId) {
  const { data, error } = await supabase
    .from('event_feedback')
    .select(`
      id,
      user_id,
      event_id,
      created_at,
      updated_at,
      rsvp_status,
      overall_rating,
      content_rating,
      speakers_rating,
      logistics_rating,
      venue_rating,
      communication_rating,
      worked_well,
      could_improve,
      future_suggestions,
      interest_level,
      comments,
      comment,
      profiles:user_id(full_name, avatar_url)
    `)
    .eq('event_id', eventId)
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function getEventAttendeeStatuses(eventId, userIds) {
  const { data, error } = await supabase
    .from('event_attendees')
    .select('user_id, attendance_status')
    .eq('event_id', eventId)
    .in('user_id', Array.from(new Set(userIds)));
  if (error) throw error;
  return data || [];
}

export async function getEventRsvpStatuses(eventId, userIds) {
  const { data, error } = await supabase
    .from('event_rsvps')
    .select('user_id, attendance_status')
    .eq('event_id', eventId)
    .in('user_id', Array.from(new Set(userIds)));
  if (error) throw error;
  return data || [];
}

export async function getFeaturedEvents(isAdmin = false) {
  let q = supabase
    .from('events')
    .select('id, title, start_date, end_date, featured_image_url, is_featured')
    .eq('is_featured', true)
    .order('is_featured', { ascending: false })
    .order('start_date', { ascending: true })
    .limit(8);

  if (!isAdmin) {
    q = q.eq('is_published', true).eq('approval_status', 'approved');
  }

  const { data, error } = await q;
  if (error) throw error;
  return data || [];
}

export async function getEvents({ isAdmin, activeCategory, sortBy, nowIso }) {
  let query = supabase
    .from('events')
    .select(`
      id,
      title,
      description,
      category,
      start_date,
      end_date,
      featured_image_url,
      is_virtual,
      event_type,
      venue,
      location,
      is_published,
      approval_status
    `);

  if (!isAdmin) {
    query = query.eq('is_published', true).eq('approval_status', 'approved');
  }

  if (activeCategory !== 'all' && activeCategory !== 'virtual' && activeCategory !== 'in-person') {
    query = query.eq('category', activeCategory);
  }

  if (sortBy === 'upcoming') {
    query = query
      .gt('start_date', nowIso)
      .order('start_date', { ascending: true });
  } else if (sortBy === 'closed') {
    query = query
      .or(`end_date.lt.${nowIso},and(end_date.is.null,start_date.lt.${nowIso})`)
      .order('end_date', { ascending: false, nullsFirst: true })
      .order('start_date', { ascending: false });
  } else {
    query = query.order('start_date', { ascending: true });
  }

  query = query.limit(500);

  const { data, error } = await query;
  if (error) throw error;
  return data || [];
}

export async function getEventAttendanceCounts(eventIds) {
  const { data, error } = await supabase.rpc('get_event_attendance_counts', { p_event_ids: eventIds });
  if (error) throw error;
  return data || [];
}

export async function getEventRsvpStatusesForCounts(eventIds) {
  const { data, error } = await supabase
    .from('event_rsvps')
    .select('event_id, attendance_status')
    .in('event_id', eventIds);
  if (error) throw error;
  return data || [];
}

export async function getEventAttendeeStatusesForCounts(eventIds) {
  const { data, error } = await supabase
    .from('event_attendees')
    .select('event_id, attendance_status')
    .in('event_id', eventIds);
  if (error) throw error;
  return data || [];
}

export async function getEventFeedbackCsv(eventId) {
  const { data, error } = await supabase.rpc('admin_get_event_feedback_csv', { p_event_id: eventId });
  if (error) throw error;
  return data;
}

export async function getEventVolunteers(eventId) {
  const { data, error } = await supabase.rpc('admin_get_event_volunteers', { p_event_id: eventId });
  if (error) throw error;
  const rows = Array.isArray(data) ? data : (data ? [data].flat() : []);
  return rows;
}

export async function deleteEventSafe(eventId) {
  const { error } = await supabase.rpc('delete_event_safe', { p_event_id: eventId });
  if (error) throw error;
}

export async function upsertEventRsvp(record) {
  const { error } = await supabase.rpc('upsert_event_rsvp', {
    p_event_id: record.event_id,
    p_user_id: record.user_id,
    p_attendance_status: record.attendance_status ?? 'going',
    p_is_waitlisted: record.is_waitlisted ?? false,
    p_wants_to_volunteer: record.wants_to_volunteer ?? false,
  });
  if (error) throw error;
}

export async function getEventAttendeesWithProfiles(eventId, { attendanceStatus = 'going' } = {}) {
  let { data, error } = await supabase
    .from('event_attendees')
    .select(`
      id,
      user_id,
      attendance_status,
      is_waitlisted,
      profiles:profiles(
        id,
        full_name,
        first_name,
        last_name,
        avatar_url,
        role,
        current_position
      )
    `)
    .eq('event_id', eventId)
    .eq('attendance_status', attendanceStatus);

  if (error) throw error;
  let rows = data || [];
  const missing = rows.filter(r => !r.profiles && r.user_id).map(r => r.user_id);
  if (missing.length > 0) {
    const { data: profs, error: pErr } = await supabase
      .from('profiles_with_roles')
      .select('id, full_name, first_name, last_name, avatar_url, effective_role, current_position')
      .in('id', Array.from(new Set(missing)));
    if (!pErr && Array.isArray(profs)) {
      const pMap = new Map(profs.map(p => [p.id, p]));
      rows = rows.map(r => (r.profiles ? r : { ...r, profiles: pMap.get(r.user_id) || null }));
    }
  }
  return rows;
}

export async function getEventAttendeeCount(eventId, { attendanceStatus = 'going', waitlisted = false } = {}) {
  const { data, error } = await supabase.rpc('count_event_attendees', {
    p_event_id: eventId,
    p_attendance_status: attendanceStatus,
    p_is_waitlisted: waitlisted,
  });
  if (error) throw error;
  return data ?? 0;
}

export async function upsertEventAttendee(record) {
  const { error } = await supabase.rpc('upsert_event_rsvp', {
    p_event_id: record.event_id,
    p_user_id: record.user_id,
    p_attendance_status: record.attendance_status ?? 'going',
    p_is_waitlisted: record.is_waitlisted ?? false,
    p_wants_to_volunteer: record.wants_to_volunteer ?? false,
  });
  if (error) throw error;
}

export async function deleteEventAttendee(eventId, userId) {
  const { error } = await supabase.rpc('upsert_event_rsvp', {
    p_event_id: eventId,
    p_user_id: userId,
    p_attendance_status: 'not_going',
    p_is_waitlisted: false,
    p_wants_to_volunteer: false,
  });
  if (error) throw error;
}

export async function submitEventFeedback(eventId, userId, { rating, comments }) {
  const payload = {
    event_id: eventId,
    user_id: userId,
    rating: Math.round(Number(rating)),
    comments,
  };

  const { data: existing, error: selErr } = await supabase
    .from('event_feedback')
    .select('id')
    .eq('event_id', eventId)
    .eq('user_id', userId)
    .maybeSingle();
  if (selErr) throw selErr;

  if (existing?.id) {
    const { error: updErr } = await supabase
      .from('event_feedback')
      .update({ rating: payload.rating, comments: payload.comments })
      .eq('id', existing.id);
    if (updErr) throw updErr;
  } else {
    const { error: insErr } = await supabase
      .from('event_feedback')
      .insert(payload);
    if (insErr) throw insErr;
  }
}

export async function uploadEventImage(file, objectPath, options = {}) {
  const { error: upErr } = await supabase.storage
    .from('event-images')
    .upload(objectPath, file, {
      upsert: options.upsert ?? false,
      contentType: options.contentType || file.type || 'application/octet-stream',
      cacheControl: options.cacheControl || '31536000',
    });
  if (upErr) throw upErr;

  const { data: pub } = supabase.storage.from('event-images').getPublicUrl(objectPath);
  return pub?.publicUrl || null;
}

export async function getEventGroups(eventId) {
  return supabase
    .from('event_groups')
    .select(`
      id,
      group:group_id (id, name, description, group_avatar_url, member_count)
    `)
    .eq('event_id', eventId);
}

export async function getAvailableGroupsForEvent(eventId) {
  const { data: linked, error: linkedErr } = await supabase
    .from('event_groups')
    .select('group_id')
    .eq('event_id', eventId);
  if (linkedErr) return { data: null, error: linkedErr };

  const linkedIds = (linked || []).map((r) => r.group_id);
  const query = supabase
    .from('groups')
    .select('id, name, description, group_avatar_url, member_count')
    .eq('is_approved', true)
    .eq('is_rejected', false)
    .order('name', { ascending: true });

  if (linkedIds.length > 0) {
    query.not('id', 'in', `(${linkedIds.join(',')})`);
  }

  return query;
}

export async function linkGroupToEvent(eventId, groupId) {
  return supabase
    .from('event_groups')
    .insert({ event_id: eventId, group_id: groupId })
    .select()
    .single();
}

export async function unlinkGroupFromEvent(eventId, groupId) {
  return supabase
    .from('event_groups')
    .delete()
    .eq('event_id', eventId)
    .eq('group_id', groupId);
}

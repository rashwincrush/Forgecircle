/**
 * @fileoverview Groups/Chapters privacy export / data portability utility
 * Generates a structured JSON export of a user's group-related personal data
 * for GDPR / DPDP compliance. No secrets or PII of other users are included.
 *
 * Covered data:
 * - Group memberships and roles
 * - Posts created by the user
 * - Comments created by the user
 * - Polls created by the user
 * - Resources uploaded by the user
 * - Campaigns created by the user
 *
 * Usage:
 *   const blob = await exportGroupData(userId);
 *   downloadJSON(blob, `group-data-${userId}.json`);
 */

import { supabase } from './supabase';
import logger from './logger';

/**
 * Fetches all group-related personal data for a user.
 * @param {string} userId
 * @returns {Promise<object|null>} structured data object or null on error
 */
export async function exportGroupData(userId) {
  if (!userId) {
    logger.error('[groupPrivacyExport] userId required');
    return null;
  }

  try {
    const [memberships, posts, comments, polls, resources, campaigns] = await Promise.all([
      supabase
        .schema('forge')
        .from('group_members')
        .select('group_id, role, status, joined_at, created_at')
        .eq('user_id', userId)
        .order('joined_at', { ascending: false }),
      supabase
        .schema('forge')
        .from('group_posts')
        .select('id, group_id, content, status, created_at, updated_at')
        .eq('user_id', userId)
        .order('created_at', { ascending: false }),
      supabase
        .schema('forge')
        .from('group_comments')
        .select('id, post_id, content, created_at, edited_at, is_edited')
        .eq('author_id', userId)
        .order('created_at', { ascending: false }),
      supabase
        .schema('forge')
        .from('group_polls')
        .select('id, group_id, question, description, status, created_at')
        .eq('author_id', userId)
        .order('created_at', { ascending: false }),
      // NOTE: group_resources and group_campaigns are not yet migrated to the forge schema
      supabase
        .from('group_resources')
        .select('id, group_id, title, description, resource_type, url, created_at')
        .eq('uploaded_by', userId)
        .order('created_at', { ascending: false }),
      supabase
        .from('group_campaigns')
        .select('id, group_id, title, description, goal_amount, status, created_at')
        .eq('created_by', userId)
        .order('created_at', { ascending: false }),
    ]);

    const payload = {
      exported_at: new Date().toISOString(),
      user_id: userId,
      module: 'groups',
      memberships: memberships.error ? [] : (memberships.data || []),
      posts: posts.error ? [] : (posts.data || []),
      comments: comments.error ? [] : (comments.data || []),
      polls: polls.error ? [] : (polls.data || []),
      resources: resources.error ? [] : (resources.data || []),
      campaigns: campaigns.error ? [] : (campaigns.data || []),
    };

    return payload;
  } catch (err) {
    logger.error('[groupPrivacyExport] export failed:', err);
    return null;
  }
}

/**
 * Converts an object to a downloadable JSON Blob.
 * @param {object} data
 * @returns {Blob}
 */
export function toJSONBlob(data) {
  return new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
}

/**
 * Triggers a browser download of the exported data.
 * @param {Blob} blob
 * @param {string} filename
 */
export function downloadJSON(blob, filename) {
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}

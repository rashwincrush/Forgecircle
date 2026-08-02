import { supabase } from '../utils/supabase';
import DOMPurify from 'dompurify';
import { withRetry } from '../utils/withRetry';
import { buildNewsImagePath } from '../utils/storagePath';
import { validateImageFile } from '../utils/fileValidation';
import { requireAdmin } from './apiHelpers';

// ─── Constants ─────────────────────────────────────────────────────────────
const MAX_COMMENT_LENGTH = 2000;

// ─── Constants ─────────────────────────────────────────────────────────────
const NEWS_TABLE = 'news';
const CATEGORIES_TABLE = 'news_categories';
const VIEWS_TABLE = 'news_views';
const STORAGE_BUCKET = 'news-images';

const PUBLISHED_FIELDS = `
  id, title, slug, excerpt, content, featured, view_count, featured_image_url, published_at, created_at,
  author:author_id(id, full_name, avatar_url),
  category:category_id(id, name, slug)
`;

const ADMIN_FIELDS = `
  id, title, slug, excerpt, status, featured, view_count, featured_image_url, featured_image_path,
  published_at, expires_at, created_at, updated_at,
  author:author_id(id, full_name),
  category:category_id(id, name),
  group:group_id(id, name)
`;

// ─── Helpers ─────────────────────────────────────────────────────────────────

function sanitizeNewsInput(data) {
  const out = { ...data };
  if (out.title) out.title = DOMPurify.sanitize(out.title.trim());
  if (out.excerpt) out.excerpt = DOMPurify.sanitize(out.excerpt.trim());
  if (out.content) out.content = DOMPurify.sanitize(out.content.trim());
  return out;
}

function buildSlug(title) {
  const base = title.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').substring(0, 50);
  return `${base}-${Date.now()}`;
}

// ─── Reader APIs ─────────────────────────────────────────────────────────────

export async function fetchPublishedNews({ categoryId, search, offset = 0, limit = 20 } = {}) {
  return withRetry(async () => {
    let query = supabase
      .from(NEWS_TABLE)
      .select(PUBLISHED_FIELDS, { count: 'exact' })
      .eq('status', 'published')
      .or(`expires_at.is.null,expires_at.gte.${new Date().toISOString()}`)
      .order('featured', { ascending: false })
      .order('created_at', { ascending: false })
      .range(offset, offset + limit - 1);

    if (categoryId && categoryId !== 'all') {
      query = query.eq('category_id', categoryId);
    }
    if (search?.trim?.()) {
      // P3-SEC: Limit search term length to prevent expensive queries
      const trimmedSearch = search.trim().slice(0, 200);
      query = query.or(`title.ilike.%${trimmedSearch}%,excerpt.ilike.%${trimmedSearch}%`);
    }

    const { data, error, count } = await query;
    if (error) throw error;
    return { items: data || [], count: count || 0 };
  }, { maxRetries: 2, delayMs: 800 });
}

export async function fetchNewsBySlug(slug) {
  return withRetry(async () => {
    const { data, error } = await supabase
      .from(NEWS_TABLE)
      .select(`
        id, title, slug, excerpt, content, featured, status, view_count, featured_image_url,
        published_at, created_at, updated_at, group_id,
        author:author_id(id, full_name, avatar_url),
        category:category_id(id, name, slug)
      `)
      .eq('slug', slug)
      .limit(1);

    if (error) throw error;
    return data?.[0] || null;
  }, { maxRetries: 2, delayMs: 800 });
}

export async function fetchNewsCategories() {
  const { data, error } = await supabase
    .from(CATEGORIES_TABLE)
    .select('id, name, slug')
    .order('name');
  if (error) throw error;
  return data || [];
}

export async function fetchWidgetNews(limit = 5) {
  return withRetry(async () => {
    const { data, error } = await supabase
      .from(NEWS_TABLE)
      .select(`
        id, title, slug, excerpt, featured, featured_image_url, published_at,
        author:author_id(full_name),
        category:category_id(name)
      `)
      .eq('status', 'published')
      .or(`expires_at.is.null,expires_at.gte.${new Date().toISOString()}`)
      .order('featured', { ascending: false })
      .order('created_at', { ascending: false })
      .limit(limit);

    if (error) throw error;
    return data || [];
  }, { maxRetries: 2, delayMs: 800 });
}

// ─── Admin APIs ──────────────────────────────────────────────────────────────

export async function fetchAllNews({ status, search, offset = 0, limit = 25 } = {}) {
  return withRetry(async () => {
    let query = supabase
      .from(NEWS_TABLE)
      .select(ADMIN_FIELDS, { count: 'exact' })
      .order('created_at', { ascending: false })
      .range(offset, offset + limit - 1);

    if (status && status !== 'all') {
      query = query.eq('status', status);
    }
    if (search?.trim?.()) {
      // P3-SEC: Limit search term length to prevent expensive queries
      const trimmedSearch = search.trim().slice(0, 200);
      query = query.or(`title.ilike.%${trimmedSearch}%,excerpt.ilike.%${trimmedSearch}%`);
    }

    const { data, error, count } = await query;
    if (error) throw error;
    return { items: data || [], count: count || 0 };
  }, { maxRetries: 2, delayMs: 800 });
}

export async function createNewsArticle({ title, excerpt, content, categoryId, status, expiresAt, scheduledAt, seoTitle, seoDescription, imageFile, userId }) {
  await requireAdmin();
  const slug = buildSlug(title);
  const insert = sanitizeNewsInput({
    title: title.trim(),
    slug,
    excerpt: excerpt?.trim() || null,
    content: content.trim(),
    category_id: categoryId || null,
    status: status || 'draft',
    expires_at: expiresAt || null,
    scheduled_at: scheduledAt || null,
    seo_title: seoTitle?.trim() || null,
    seo_description: seoDescription?.trim() || null,
    author_id: userId,
  });

  let { data: inserted, error } = await supabase.schema('public').from(NEWS_TABLE).insert(insert).select().single();

  // Fallback: if new columns don't exist yet, retry without them
  if (error && /column.*does not exist|column.*is not known|Could not find.*column|schema cache/i.test(error.message)) {
    const fallback = { ...insert };
    delete fallback.scheduled_at;
    delete fallback.seo_title;
    delete fallback.seo_description;
    const result = await supabase.schema('public').from(NEWS_TABLE).insert(fallback).select().single();
    inserted = result.data;
    error = result.error;
  }

  if (error) throw error;

  let imageUrl = '';
  let imagePath = '';
  if (imageFile) {
    const uploadResult = await uploadNewsImage(imageFile, inserted.id, userId);
    imageUrl = uploadResult.url;
    imagePath = uploadResult.path;
    const { error: updErr } = await supabase.schema('public').from(NEWS_TABLE)
      .update({ featured_image_url: imageUrl, featured_image_path: imagePath })
      .eq('id', inserted.id);
    if (updErr) {
      await removeNewsImage(imagePath);
      throw updErr;
    }
  }

  return { ...inserted, featured_image_url: imageUrl, featured_image_path: imagePath };
}

export async function updateNewsArticle(id, { title, excerpt, content, categoryId, status, expiresAt, scheduledAt, seoTitle, seoDescription, featured, publishedAt }) {
  await requireAdmin();
  const updates = sanitizeNewsInput({
    title: title?.trim(),
    excerpt: excerpt?.trim() || null,
    content: content?.trim(),
    category_id: categoryId || null,
    status: status || undefined,
    expires_at: expiresAt || null,
    scheduled_at: scheduledAt || null,
    seo_title: seoTitle?.trim() || null,
    seo_description: seoDescription?.trim() || null,
    featured: featured !== undefined ? featured : undefined,
    published_at: publishedAt || undefined,
  });

  // Remove undefined keys
  Object.keys(updates).forEach((k) => updates[k] === undefined && delete updates[k]);

  let { error } = await supabase.schema('public').from(NEWS_TABLE).update(updates).eq('id', id);

  // Fallback: if new columns don't exist yet, retry without them
  if (error && /column.*does not exist|column.*is not known|Could not find.*column|schema cache/i.test(error.message)) {
    const fallback = { ...updates };
    delete fallback.scheduled_at;
    delete fallback.seo_title;
    delete fallback.seo_description;
    const result = await supabase.schema('public').from(NEWS_TABLE).update(fallback).eq('id', id);
    error = result.error;
  }

  if (error) throw error;
}

export async function updateNewsImage(id, imageFile, userId, oldImagePath) {
  await requireAdmin();
  const uploadResult = await uploadNewsImage(imageFile, id, userId);
  const { error } = await supabase.schema('public').from(NEWS_TABLE)
    .update({ featured_image_url: uploadResult.url, featured_image_path: uploadResult.path })
    .eq('id', id);
  if (error) {
    await removeNewsImage(uploadResult.path);
    throw error;
  }
  if (oldImagePath && oldImagePath !== uploadResult.path) {
    await removeNewsImage(oldImagePath);
  }
  return uploadResult;
}

export async function deleteNewsArticle(id, imagePath) {
  await requireAdmin();
  const { error } = await supabase.schema('public').from(NEWS_TABLE).delete().eq('id', id);
  if (error) throw error;
  if (imagePath) {
    await removeNewsImage(imagePath);
  }
}

export async function bulkDeleteNewsArticles(ids, items) {
  await requireAdmin();
  const imagePaths = (items || [])
    .filter((n) => ids.includes(n.id) && n.featured_image_path)
    .map((n) => n.featured_image_path);

  const { error } = await supabase.schema('public').from(NEWS_TABLE).delete().in('id', ids);
  if (error) throw error;

  if (imagePaths.length > 0) {
    await supabase.storage.from(STORAGE_BUCKET).remove(imagePaths);
  }
}

export async function changeNewsStatus(id, newStatus) {
  await requireAdmin();
  const updates = { status: newStatus };
  if (newStatus === 'published') {
    updates.published_at = new Date().toISOString();
  }
  const { error } = await supabase.schema('public').from(NEWS_TABLE).update(updates).eq('id', id);
  if (error) throw error;

  // TS-NEWS-10: When an article is published, send push notifications to all
  // eligible users. Fire-and-forget — must not crash the status change.
  if (newStatus === 'published') {
    notifyNewsPublished(id).catch((e) => {
      // eslint-disable-next-line no-console
      console.warn('notifyNewsPublished: non-fatal failure', e?.message || e);
    });
  }
}

/**
 * TS-NEWS-10 — Notify all eligible users when a news article is published.
 * Fetches the article (for slug/title) and all approved, non-deleted users,
 * then inserts a 'news_published' notification for each via the notify_user RPC.
 * Fire-and-forget — must not crash the parent workflow.
 * @param {string} articleId — UUID of the published news article
 * @returns {Promise<{ error: any | null, notified: number }>}
 */
export async function notifyNewsPublished(articleId) {
  try {
    // Fetch the article to get its title and slug for the notification link
    const { data: article, error: artErr } = await supabase
      .from(NEWS_TABLE)
      .select('id, title, slug')
      .eq('id', articleId)
      .maybeSingle();
    if (artErr || !article) {
      return { error: artErr || null, notified: 0 };
    }

    // Fetch all eligible users (approved and not deleted)
    const { data: users, error: usersErr } = await supabase
      .schema('public')
      .from('profiles')
      .select('id')
      .eq('lifecycle_status', 'active')
      .eq('is_deleted', false);
    if (usersErr || !users || users.length === 0) {
      return { error: usersErr || null, notified: 0 };
    }

    const recipientIds = users.map((u) => u.id).filter(Boolean);
    if (recipientIds.length === 0) return { error: null, notified: 0 };

    const title = 'New Article Published';
    const message = `A new article "${article.title}" has been published. Read it on the News feed.`;
    const link = `/news/${article.slug}`;
    const metadata = {
      entity_type: 'news',
      entity_id: article.id,
      article_title: article.title,
      article_slug: article.slug,
    };

    // Use notify_user RPC for each recipient (SECURITY DEFINER bypasses RLS)
    const results = await Promise.all(
      recipientIds.map((rid) =>
        supabase.schema('public').rpc('notify_user', {
          p_recipient_id: rid,
          p_type: 'news_published',
          p_title: title,
          p_message: message,
          p_link: link,
          p_metadata: metadata,
        })
      )
    );
    const firstError = results.find((r) => r.error)?.error || null;
    return { error: firstError, notified: recipientIds.length };
  } catch (e) {
    return { error: e, notified: 0 };
  }
}

export async function toggleNewsFeatured(id, current) {
  await requireAdmin();
  const { error } = await supabase.schema('public').from(NEWS_TABLE).update({ featured: !current }).eq('id', id);
  if (error) throw error;
}

// ─── Group Announcement APIs ─────────────────────────────────────────────────

export async function fetchGroupAnnouncements(groupId) {
  const { data, error } = await supabase
    .from(NEWS_TABLE)
    .select(`
      id, title, slug, excerpt, content, featured, status, view_count, featured_image_url, featured_image_path,
      published_at, created_at, updated_at, category_id,
      author:author_id(id, full_name, avatar_url),
      category:category_id(id, name, slug)
    `)
    .eq('group_id', groupId)
    .eq('status', 'published')
    .order('featured', { ascending: false })
    .order('created_at', { ascending: false });

  if (error) throw error;
  return data || [];
}

/**
 * TS-GRP-12 — Notify group members about a new announcement.
 * Fetches the group name and active member IDs, then sends a 'group'
 * notification to each via the notify_user RPC. Capped at 50 recipients
 * for performance with large groups.
 * Fire-and-forget — must not crash the parent workflow.
 * @param {string} groupId
 */
async function notifyGroupMembersAnnouncement(groupId) {
  try {
    // Fetch the group name for the notification message
    const { data: group, error: groupErr } = await supabase
      .schema('public')
      .from('groups')
      .select('name')
      .eq('id', groupId)
      .maybeSingle();
    if (groupErr || !group) return;
    const groupName = group.name;

    // Cap at 50 members to avoid performance issues with large groups
    const { data: members, error: membersErr } = await supabase
      .schema('public')
      .from('group_members')
      .select('user_id')
      .eq('group_id', groupId)
      .eq('status', 'approved')
      .limit(50);
    if (membersErr || !members || members.length === 0) return;

    const memberIds = members.map((m) => m.user_id).filter(Boolean);
    if (!memberIds.length) return;

    await Promise.all(
      memberIds.map((memberId) =>
        supabase.schema('public').rpc('notify_user', {
          p_recipient_id: memberId,
          p_type: 'group',
          p_title: 'New Group Announcement',
          p_message: `New announcement in "${groupName}".`,
          p_link: `/groups/${groupId}`,
          p_metadata: { entity_type: 'group', group_id: groupId, group_name: groupName },
        })
      )
    );
  } catch (e) {
    // eslint-disable-next-line no-console
    console.warn('notifyGroupMembersAnnouncement: non-fatal failure', e?.message || e);
  }
}

export async function createGroupAnnouncement({ title, excerpt, content, groupId, categoryId, status, imageFile, userId }) {
  await requireAdmin();
  const slug = buildSlug(title);
  const insert = sanitizeNewsInput({
    title: title.trim(),
    slug,
    excerpt: excerpt?.trim() || null,
    content: content.trim(),
    group_id: groupId,
    category_id: categoryId || null,
    status: status || 'published',
    author_id: userId,
  });

  const { data: inserted, error } = await supabase.schema('public').from(NEWS_TABLE).insert(insert).select().single();
  if (error) throw error;

  if (imageFile) {
    const uploadResult = await uploadNewsImage(imageFile, inserted.id, userId);
    await supabase.schema('public').from(NEWS_TABLE)
      .update({ featured_image_url: uploadResult.url, featured_image_path: uploadResult.path })
      .eq('id', inserted.id);
  }

  // TS-GRP-12: Fire-and-forget notification to group members about the new announcement
  if (inserted && (inserted.status || status) === 'published') {
    notifyGroupMembersAnnouncement(groupId).catch((e) => {
      // eslint-disable-next-line no-console
      console.warn('notifyGroupMembersAnnouncement: non-fatal failure', e?.message || e);
    });
  }

  return inserted;
}

export async function updateGroupAnnouncement(id, { title, excerpt, content, featured, status, categoryId }) {
  await requireAdmin();
  const updates = sanitizeNewsInput({
    title: title?.trim(),
    excerpt: excerpt?.trim() || null,
    content: content?.trim(),
    featured: featured !== undefined ? featured : undefined,
    status: status || undefined,
    category_id: categoryId || null,
  });
  Object.keys(updates).forEach((k) => updates[k] === undefined && delete updates[k]);

  const { error } = await supabase.schema('public').from(NEWS_TABLE).update(updates).eq('id', id);
  if (error) throw error;
}

export async function deleteGroupAnnouncement(id, imagePath) {
  await deleteNewsArticle(id, imagePath);
}

// ─── View Tracking ───────────────────────────────────────────────────────────

export async function trackNewsView(newsId, userId) {
  const { error } = await supabase.from(VIEWS_TABLE).insert({ news_id: newsId, user_id: userId });
  // Silently ignore unique-constraint violations (already viewed)
  if (error && !error.message?.includes('duplicate')) {
    // eslint-disable-next-line no-console
    console.warn('News view tracking error:', error.message);
  }
}

// ─── Storage ─────────────────────────────────────────────────────────────────

const ALLOWED_IMAGE_TYPES = ['image/jpeg', 'image/png', 'image/webp', 'image/gif'];
const MAX_IMAGE_SIZE = 5 * 1024 * 1024;

// P1-SEC: Validate news images with magic bytes (not just MIME type)
export async function validateNewsImage(file) {
  if (!file) return { valid: false, error: 'No file provided' };
  if (!ALLOWED_IMAGE_TYPES.includes(file.type)) {
    return { valid: false, error: 'Only JPG, PNG, WebP, and GIF images are allowed' };
  }
  if (file.size > MAX_IMAGE_SIZE) {
    return { valid: false, error: 'Image must be under 5MB' };
  }
  // P1-SEC: Magic bytes validation to prevent forged file types
  const magicCheck = await validateImageFile(file);
  if (!magicCheck.valid) {
    return { valid: false, error: magicCheck.error || 'File content does not match its type' };
  }
  return { valid: true };
}

export async function uploadNewsImage(file, newsId, userId) {
  const validation = await validateNewsImage(file);
  if (!validation.valid) throw new Error(validation.error);

  const { data: profileData, error: profileError } = await supabase.schema('public').rpc('get_my_profile_full');
  const profile = Array.isArray(profileData) ? profileData[0] : profileData;
  if (profileError || !profile?.tenant_id) {
    throw new Error('Unable to resolve tenant for news image upload');
  }
  const tenantId = profile.tenant_id;

  const ext = (file.name.split('.').pop() || 'jpg').toLowerCase();
  const objectPath = buildNewsImagePath(tenantId, newsId, `${userId}-${Date.now()}.${ext}`);

  const { error: uploadError } = await supabase.storage.from(STORAGE_BUCKET).upload(objectPath, file, {
    upsert: true,
    contentType: file.type || `image/${ext}`,
    cacheControl: '31536000',
  });

  if (uploadError) throw uploadError;

  const { data: pub } = supabase.storage.from(STORAGE_BUCKET).getPublicUrl(objectPath);
  return { url: pub?.publicUrl || '', path: objectPath };
}

export async function removeNewsImage(path) {
  if (!path) return;
  await supabase.storage.from(STORAGE_BUCKET).remove([path]).catch(() => {});
}

// ─── Realtime ────────────────────────────────────────────────────────────────

export function subscribeToNewsChanges(tenantId, callback) {
  const channel = supabase
    .channel(`realtime:news-${tenantId || 'all'}`, { config: { private: true } })
    .on(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: NEWS_TABLE,
        filter: tenantId ? `tenant_id=eq.${tenantId}` : undefined,
      },
      callback
    )
    .subscribe();

  return channel;
}

export function unsubscribeFromNewsChanges(channel) {
  if (channel) supabase.removeChannel(channel);
}

// ─── Scheduled Publishing ────────────────────────────────────────────────────

export async function scheduleNewsArticle(id, scheduledAt) {
  await requireAdmin();
  const { error } = await supabase
    .from(NEWS_TABLE)
    .update({ scheduled_at: scheduledAt, status: 'draft' })
    .eq('id', id);
  if (error) throw error;
}

export async function publishScheduledNews() {
  const { data, error } = await supabase.schema('public').rpc('publish_scheduled_news');
  if (error) throw error;
  return data || 0;
}

// ─── SEO ───────────────────────────────────────────────────────────────────────

export async function updateNewsSeo(id, { seoTitle, seoDescription }) {
  await requireAdmin();
  const { error } = await supabase
    .from(NEWS_TABLE)
    .update({ seo_title: seoTitle || null, seo_description: seoDescription || null })
    .eq('id', id);
  if (error) throw error;
}

// ─── Comments ──────────────────────────────────────────────────────────────────

export async function fetchNewsComments(newsId) {
  const { data, error } = await supabase
    .schema('public')
    .from('news_comments')
    .select(`
      id, content, created_at, updated_at, parent_id,
      user:user_id(id, full_name, avatar_url)
    `)
    .eq('news_id', newsId)
    .order('created_at', { ascending: true });
  if (error) throw error;
  return data || [];
}

export async function createNewsComment({ newsId, userId, content, parentId }) {
  const sanitized = DOMPurify.sanitize(content.trim());
  if (!sanitized) throw new Error('Comment cannot be empty');
  if (sanitized.length > MAX_COMMENT_LENGTH) throw new Error(`Comment must be under ${MAX_COMMENT_LENGTH} characters`);
  // Backend rate-limiting check
  const { data: rateOk, error: rateErr } = await supabase.schema('public').rpc('check_news_comment_rate_limit', { p_user_id: userId });
  if (rateErr) {
    // If RPC doesn't exist, fall through silently
    if (!/function.*does not exist/i.test(rateErr.message)) throw rateErr;
  } else if (rateOk === false) {
    throw new Error('Rate limit exceeded. Please wait before posting more comments.');
  }
  const { data, error } = await supabase
    .schema('public')
    .from('news_comments')
    .insert({ news_id: newsId, user_id: userId, content: sanitized, parent_id: parentId || null })
    .select()
    .single();
  if (error) throw error;
  return data;
}

export async function updateNewsComment(id, content) {
  const sanitized = DOMPurify.sanitize(content.trim());
  if (!sanitized) throw new Error('Comment cannot be empty');
  if (sanitized.length > MAX_COMMENT_LENGTH) throw new Error(`Comment must be under ${MAX_COMMENT_LENGTH} characters`);
  const { error } = await supabase
    .schema('public')
    .from('news_comments')
    .update({ content: sanitized })
    .eq('id', id);
  if (error) throw error;
}

export async function deleteNewsComment(id) {
  const { error } = await supabase.schema('public').from('news_comments').delete().eq('id', id);
  if (error) throw error;
}

// ─── Analytics ───────────────────────────────────────────────────────────────

/**
 * Log news analytics access to the admin_analytics_audit_log table.
 * Called before/after each analytics RPC so that news analytics views are
 * auditable. Failures are swallowed so they never break the analytics call.
 * @param {string} rpcName - the RPC function name being accessed
 * @param {object} [extra] - optional extra metadata to include
 */
export async function logNewsAnalyticsAccess(rpcName, extra = {}) {
  try {
    const { data: { user } } = await supabase.auth.getUser();
    if (!user) return;
    const { data: profileData } = await supabase
      .from('profiles')
      .select('tenant_id')
      .eq('id', user.id)
      .maybeSingle();
    const tenantId = profileData?.tenant_id;
    if (!tenantId) return;
    const { error } = await supabase.from('admin_analytics_audit_log').insert({
      admin_id: user.id,
      function_name: rpcName,
      tenant_id: tenantId,
      parameters: {
        action: 'news_analytics_view',
        rpc: rpcName,
        timestamp: new Date().toISOString(),
        ...extra,
      },
    });
    if (error && !/permission|rls|denied/i.test(error.message)) {
      // eslint-disable-next-line no-console
      console.warn('logNewsAnalyticsAccess: non-fatal insert error', error.message);
    }
  } catch (e) {
    // Audit logging must never break the analytics call itself
    // eslint-disable-next-line no-console
    console.warn('logNewsAnalyticsAccess: failed', e?.message || e);
  }
}

export async function fetchNewsViewsOverTime(days = 30) {
  await logNewsAnalyticsAccess('get_news_views_over_time', { p_days: days });
  const { data, error } = await supabase.schema('public').rpc('get_news_views_over_time', { p_days: days });
  if (error && /function.*does not exist/i.test(error.message)) return [];
  if (error) throw error;
  return data || [];
}

export async function fetchPopularNews(limit = 10, days = 30) {
  await logNewsAnalyticsAccess('get_popular_news', { p_limit: limit, p_days: days });
  const { data, error } = await supabase.schema('public').rpc('get_popular_news', { p_limit: limit, p_days: days });
  if (error && /function.*does not exist/i.test(error.message)) return [];
  if (error) throw error;
  return data || [];
}

export async function fetchNewsCategoryStats() {
  await logNewsAnalyticsAccess('get_news_category_stats');
  const { data, error } = await supabase.schema('public').rpc('get_news_category_stats');
  if (error && /function.*does not exist/i.test(error.message)) return [];
  if (error) throw error;
  return data || [];
}

export async function fetchNewsAdminStats() {
  await logNewsAnalyticsAccess('get_news_admin_stats');
  const { data, error } = await supabase.schema('public').rpc('get_news_admin_stats');
  if (error && /function.*does not exist|procedure.*does not exist/i.test(error.message)) {
    return [];
  }
  if (error) throw error;
  return data || [];
}

export async function exportNewsAnalytics({ format = 'json', days = 30 } = {}) {
  await logNewsAnalyticsAccess('export_news_analytics', { p_format: format, p_days: days });
  const { data, error } = await supabase.schema('public').rpc('export_news_analytics', {
    p_format: format,
    p_days: days,
  });
  if (error && /function.*does not exist/i.test(error.message)) {
    return [];
  }
  if (error) throw error;
  return data || [];
}

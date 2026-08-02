/**
 * Storage path helpers for tenant-prefixed Supabase Storage paths.
 *
 * Path conventions (agreed for pilot):
 *   tenant-logos:        {tenant_id}/logo/{filename}
 *   company-logos:       {tenant_id}/companies/{company_id}/{filename}
 *   avatars:             {tenant_id}/users/{user_id}/{filename}
 *   group_avatars:       {tenant_id}/groups/{group_id}/{filename}
 *   event-images:        {tenant_id}/events/{event_id}/{filename}
 *   news-images:         {tenant_id}/news/{news_id}/{filename}
 *   resumes:             {tenant_id}/users/{user_id}/resumes/{filename}
 *   message-attachments: {tenant_id}/conversations/{conversation_id}/{filename}
 *   offer-letters:       {tenant_id}/applications/{job_application_id}/offer-letter/{filename}
 *   support_attachments: {tenant_id}/support/{ticket_id}/{filename}
 *   csv_files:           {tenant_id}/imports/{import_batch_id}/{filename}
 */

export function sanitizeStorageName(name) {
  if (!name || typeof name !== 'string') return 'file';
  // Remove path separators and common dangerous chars, collapse whitespace
  return name
    .replace(/[\\/:*?"<>|]/g, '_')
    .replace(/\s+/g, '_')
    .slice(0, 200);
}

export function getTenantId(source, fallback = null) {
  return source?.tenant_id || fallback;
}

export function buildAvatarPath(tenantId, userId, fileName) {
  return `${tenantId}/users/${userId}/${sanitizeStorageName(fileName)}`;
}

export function buildResumePath(tenantId, userId, fileName) {
  return `${tenantId}/users/${userId}/resumes/${sanitizeStorageName(fileName)}`;
}

export function buildGroupAvatarPath(tenantId, groupId, fileName) {
  return `${tenantId}/groups/${groupId}/${sanitizeStorageName(fileName)}`;
}

export function buildEventImagePath(tenantId, eventId, fileName) {
  return `${tenantId}/events/${eventId}/${sanitizeStorageName(fileName)}`;
}

export function buildNewsImagePath(tenantId, newsId, fileName) {
  return `${tenantId}/news/${newsId}/${sanitizeStorageName(fileName)}`;
}

export function buildCompanyLogoPath(tenantId, companyId, fileName) {
  return `${tenantId}/companies/${companyId}/${sanitizeStorageName(fileName)}`;
}

export function buildTenantLogoPath(tenantId, fileName) {
  return `${tenantId}/logo/${sanitizeStorageName(fileName)}`;
}

export function buildMessageAttachmentPath(tenantId, conversationId, fileName) {
  return `${tenantId}/conversations/${conversationId}/${sanitizeStorageName(fileName)}`;
}

export function buildOfferLetterPath(tenantId, applicationId, fileName) {
  return `${tenantId}/applications/${applicationId}/offer-letter/${sanitizeStorageName(fileName)}`;
}

export function buildSupportAttachmentPath(tenantId, ticketId, fileName) {
  return `${tenantId}/support/${ticketId}/${sanitizeStorageName(fileName)}`;
}

export function buildCsvImportPath(tenantId, importBatchId, fileName) {
  return `${tenantId}/imports/${importBatchId}/${sanitizeStorageName(fileName)}`;
}

/**
 * Extract a storage object path from a legacy public URL.
 * Returns the input unchanged if it is not an HTTP URL.
 */
export function getPathFromPublicUrl(url, bucketName) {
  if (!url) return null;
  if (!/^https?:\/\//i.test(url)) return url;
  const regex = new RegExp(`/storage/v1/object/public/${bucketName}/(.+)$`);
  const match = url.match(regex);
  return match && match[1] ? match[1] : null;
}

// Help & Feedback OS — Support Attachment Upload Utility
// Batch 3: Private bucket, opaque paths, no user_id leakage, no public URLs.

import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { withRetry } from '../utils/withRetry';
import { buildSupportAttachmentPath } from '../utils/storagePath';

const BUCKET = 'support_attachments';
const MAX_FILE_SIZE = 5 * 1024 * 1024; // 5MB

const ALLOWED_MIME_TYPES = [
  'image/png',
  'image/jpeg',
  'image/jpg',
  'image/webp',
  'image/gif',
  'application/pdf',
];

const ALLOWED_EXTENSIONS = ['png', 'jpg', 'jpeg', 'webp', 'gif', 'pdf'];

export function getSafeExtension(file) {
  const mime = (file?.type || '').toLowerCase();
  if (mime.includes('png')) return 'png';
  if (mime.includes('jpeg') || mime.includes('jpg')) return 'jpg';
  if (mime.includes('webp')) return 'webp';
  if (mime.includes('gif')) return 'gif';
  if (mime.includes('pdf')) return 'pdf';
  const ext = (file?.name?.split('.').pop() || 'bin').toLowerCase();
  return ALLOWED_EXTENSIONS.includes(ext) ? ext : 'bin';
}

export function generateRandomFileName(extension) {
  const id = typeof crypto !== 'undefined' && crypto.randomUUID
    ? crypto.randomUUID()
    : `${Date.now()}-${Math.random().toString(36).substring(2, 10)}`;
  return `${id}.${extension}`;
}

/**
 * Validate a support attachment file before upload.
 * @param {File} file
 * @returns {{ valid: boolean, error?: string }}
 */
export function validateSupportAttachment(file) {
  if (!file) {
    return { valid: false, error: 'No file selected.' };
  }
  if (file.size > MAX_FILE_SIZE) {
    return { valid: false, error: `File too large. Maximum size is ${MAX_FILE_SIZE / 1024 / 1024}MB.` };
  }
  const mime = (file.type || '').toLowerCase();
  if (!ALLOWED_MIME_TYPES.includes(mime)) {
    return { valid: false, error: `File type not allowed. Allowed: ${ALLOWED_MIME_TYPES.join(', ')}.` };
  }
  const ext = getSafeExtension(file);
  if (!ALLOWED_EXTENSIONS.includes(ext)) {
    return { valid: false, error: `File extension not allowed. Allowed: ${ALLOWED_EXTENSIONS.join(', ')}.` };
  }
  return { valid: true };
}

/**
 * Upload a support attachment to the private bucket.
 * Path: {tenant_id}/support/{ticketId}/{random_filename}
 * @param {{ ticketId: string, tenantId: string, file: File }}
 * @returns {{ path: string, error?: string }}
 */
export async function uploadSupportAttachment({ ticketId, tenantId, file }) {
  const validation = validateSupportAttachment(file);
  if (!validation.valid) {
    return { path: '', error: validation.error };
  }
  if (!tenantId) {
    return { path: '', error: 'Institution not provided for support attachment upload.' };
  }

  const ext = getSafeExtension(file);
  const fileName = generateRandomFileName(ext);
  const objectPath = buildSupportAttachmentPath(tenantId, ticketId, fileName);

  const { error: uploadError } = await withRetry(
    () => supabase.storage
      .from(BUCKET)
      .upload(objectPath, file, {
        upsert: false,
        contentType: file.type || `application/octet-stream`,
        cacheControl: '3600',
      }),
    { maxRetries: 2, delayMs: 500, timeoutMs: 15000 }
  );

  if (uploadError) {
    logger.error('Support attachment upload failed:', uploadError);
    return { path: '', error: uploadError.message || 'Upload failed.' };
  }

  return { path: objectPath };
}

/**
 * Create a signed URL for a support attachment.
 * @param {string} path
 * @param {number} ttlSeconds
 * @returns {Promise<string|null>}
 */
export async function createSignedSupportAttachmentUrl(path, ttlSeconds = 600) {
  if (!path) return null;
  const { data, error } = await supabase.storage
    .from(BUCKET)
    .createSignedUrl(path, ttlSeconds);
  if (error) {
    logger.error('Signed URL creation failed:', error);
    return null;
  }
  return data?.signedUrl || null;
}

/**
 * Delete a support attachment.
 * @param {string} path
 * @returns {Promise<boolean>}
 */
export async function deleteSupportAttachment(path) {
  if (!path) return false;
  const { error } = await supabase.storage.from(BUCKET).remove([path]);
  if (error) {
    logger.error('Support attachment delete failed:', error);
    return false;
  }
  return true;
}

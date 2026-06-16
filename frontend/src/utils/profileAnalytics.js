/**
 * @fileoverview Profile Settings analytics tracking utility
 * Structured event tracking for profile workflows.
 */

import logger from './logger';

const NAMESPACE = 'profile';

export function trackProfileEvent(event, properties = {}) {
  const payload = { namespace: NAMESPACE, event, properties, timestamp: Date.now() };
  logger.log(`[Analytics:profile] ${event}`, properties);

  if (typeof window !== 'undefined' && window.va) {
    try {
      window.va('event', { name: `${NAMESPACE}:${event}`, ...properties });
    } catch (e) {
      logger.error('[Analytics] Vercel Analytics event failed:', e);
    }
  }

  return payload;
}

export const profileAnalytics = {
  viewed: () => trackProfileEvent('profile_viewed'),
  editStarted: () => trackProfileEvent('profile_edit_started'),
  editCancelled: () => trackProfileEvent('profile_edit_cancelled'),
  saved: (fieldsChanged) => trackProfileEvent('profile_saved', { fieldsChanged }),
  saveFailed: (reason) => trackProfileEvent('profile_save_failed', { reason }),
  avatarUploaded: () => trackProfileEvent('avatar_uploaded'),
  avatarDeleted: () => trackProfileEvent('avatar_deleted'),
  publicPreviewViewed: () => trackProfileEvent('public_preview_viewed'),
  securitySettingsViewed: () => trackProfileEvent('security_settings_viewed'),
  passwordChanged: (isOAuthOnly) => trackProfileEvent('password_changed', { isOAuthOnly }),
  passwordChangeFailed: (reason) => trackProfileEvent('password_change_failed', { reason }),
  dataExportRequested: () => trackProfileEvent('data_export_requested'),
  dataExportDownloaded: () => trackProfileEvent('data_export_downloaded'),
  emailChangeInitiated: () => trackProfileEvent('email_change_initiated'),
  notificationPrefChanged: (category) => trackProfileEvent('notification_pref_changed', { category }),
  quietHoursUpdated: () => trackProfileEvent('quiet_hours_updated'),
};

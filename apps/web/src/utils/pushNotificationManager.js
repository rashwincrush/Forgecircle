/**
 * pushNotificationManager — CC-01
 *
 * Manages FCM push notification registration and token management.
 * Gracefully handles cases where Firebase isn't configured.
 *
 * Usage:
 *   import { initPushNotifications, requestNotificationPermission } from '../utils/pushNotificationManager';
 *   await initPushNotifications(userId);
 */

import logger from './logger';
import { supabase } from './supabase';

const FCM_TOKENS_TABLE = 'fcm_tokens';
const NOTIFICATION_PERMISSION_KEY = 'fcm_permission_requested';

/**
 * Check if push notifications are supported in this browser.
 */
export function isPushSupported() {
  return typeof window !== 'undefined' && 'Notification' in window && 'serviceWorker' in navigator;
}

/**
 * Request notification permission from the user.
 * Returns the permission state: 'granted', 'denied', 'default'.
 */
export async function requestNotificationPermission() {
  if (!isPushSupported()) return 'denied';

  // Check if already granted
  if (Notification.permission === 'granted') return 'granted';
  if (Notification.permission === 'denied') return 'denied';

  // Request permission
  const permission = await Notification.requestPermission();
  localStorage.setItem(NOTIFICATION_PERMISSION_KEY, 'true');
  return permission;
}

/**
 * Initialize push notifications for a user.
 * - Requests permission if not already granted
 * - Registers the service worker
 * - Saves the FCM token to the database (if Firebase is configured)
 *
 * @param {string} userId - The user's UUID
 * @param {object} options - Optional config
 * @param {boolean} options.silent - If true, don't prompt for permission
 */
export async function initPushNotifications(userId, options = {}) {
  if (!userId || !isPushSupported()) return { enabled: false, reason: 'not_supported' };

  const { silent = false } = options;

  // Check permission
  let permission = Notification.permission;
  if (permission === 'default' && !silent) {
    // Only ask once
    const alreadyAsked = localStorage.getItem(NOTIFICATION_PERMISSION_KEY);
    if (!alreadyAsked) {
      permission = await requestNotificationPermission();
    }
  }

  if (permission !== 'granted') {
    return { enabled: false, reason: 'permission_denied' };
  }

  try {
    // Register service worker for push notifications
    const registration = await navigator.serviceWorker.ready;

    // Try to get FCM token if Firebase config exists
    // This is a progressive enhancement — if Firebase isn't set up,
    // we still register the service worker for local notifications
    const fcmConfigured = process.env.REACT_APP_FIREBASE_VAPID_KEY && process.env.REACT_APP_FIREBASE_MESSAGING_SENDER_ID;

    if (fcmConfigured) {
      // CC-01: When Firebase is installed and configured, FCM tokens will be
      // obtained here. Until then, we use local notifications as fallback.
      // To enable FCM: install firebase (`pnpm add firebase`) and set
      // REACT_APP_FIREBASE_VAPID_KEY and REACT_APP_FIREBASE_MESSAGING_SENDER_ID env vars.
      logger.log('FCM config detected but firebase package not installed — using local notifications');
    }

    // Fallback: use local notifications via service worker
    // This allows the app to show notifications even without FCM
    logger.log('Push notifications enabled (local fallback mode)');
    return { enabled: true, token: null, mode: 'local' };
  } catch (err) {
    logger.error('Push notification initialization failed:', err);
    return { enabled: false, reason: 'init_failed', error: err.message };
  }
}

/**
 * Save FCM token to the database for server-side push.
 */
async function saveFcmToken(userId, token) {
  try {
    const { error } = await supabase
      .from(FCM_TOKENS_TABLE)
      .upsert({
        user_id: userId,
        token,
        device_info: navigator.userAgent,
        updated_at: new Date().toISOString(),
      }, {
        onConflict: 'user_id,token',
      });

    if (error) {
      // Table might not exist — non-blocking
      logger.warn('Failed to save FCM token:', error.message);
    }
  } catch (err) {
    logger.warn('FCM token save error:', err.message);
  }
}

/**
 * Remove the FCM token for this device (e.g., on logout).
 */
export async function unregisterPushNotifications(userId) {
  if (!userId) return;
  try {
    const { error } = await supabase
      .from(FCM_TOKENS_TABLE)
      .delete()
      .eq('user_id', userId);
    if (error) logger.warn('Failed to remove FCM token:', error.message);
  } catch (err) {
    logger.warn('FCM token removal error:', err.message);
  }
}

/**
 * Show a local notification (fallback when FCM isn't configured).
 */
export function showLocalNotification(title, options = {}) {
  if (!isPushSupported() || Notification.permission !== 'granted') return;

  try {
    const notification = new Notification(title, {
      icon: '/favicon.ico',
      badge: '/favicon.ico',
      ...options,
    });

    notification.onclick = () => {
      window.focus();
      notification.close();
      if (options.data?.url) {
        // P3-SEC: Validate redirect URL is same-origin or relative path
        try {
          const url = options.data.url;
          if (url.startsWith('/') || url.startsWith('./') || url.startsWith('../')) {
            // Relative path — safe
            window.location.href = url;
          } else {
            const parsed = new URL(url);
            if (parsed.origin === window.location.origin) {
              window.location.href = url;
            } else {
              console.warn('[PushNotification] Blocked redirect to external URL:', parsed.origin);
            }
          }
        } catch {
          console.warn('[PushNotification] Invalid URL in notification data');
        }
      }
    };

    // Auto-close after 10 seconds
    setTimeout(() => notification.close(), 10000);
  } catch (err) {
    logger.warn('Local notification failed:', err.message);
  }
}

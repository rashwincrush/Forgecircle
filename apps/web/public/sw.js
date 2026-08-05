/* ForgeCircle PWA service worker — manual, no build-time precache manifest
 * Supports: offline caching, push notifications, notification clicks
 */

const CACHE_NAME = 'forgecircle-pwa-v2';
const OFFLINE_URL = '/offline.html';

const PRECACHE_ASSETS = [
  '/',
  '/offline.html',
  '/manifest.json',
  '/favicon.svg',
  '/logo.jpeg',
];

/**
 * Skip assets that should never be cached or intercepted.
 */
function shouldBypass(request) {
  if (request.method !== 'GET') return true;
  const url = new URL(request.url);
  // Skip non-origin requests (Supabase, analytics, Sentry, etc.)
  if (url.origin !== self.location.origin) return true;
  // Skip Vite HMR and source maps in development
  if (url.pathname.startsWith('/@') || url.pathname.endsWith('.map')) return true;
  return false;
}

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches
      .open(CACHE_NAME)
      .then((cache) => cache.addAll(PRECACHE_ASSETS))
      .catch((err) => {
        console.warn('[SW] Precache failed:', err);
      })
  );
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) => Promise.all(keys.map((key) => {
        if (key !== CACHE_NAME) {
          return caches.delete(key);
        }
      })))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  if (shouldBypass(event.request)) return;

  const url = new URL(event.request.url);
  const isNavigation = event.request.mode === 'navigate';

  // Navigation requests: network first, then cached shell, then offline page.
  if (isNavigation) {
    event.respondWith(
      fetch(event.request)
        .then((response) => {
          const clone = response.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(event.request, clone));
          return response;
        })
        .catch(() =>
          caches.match(event.request).then((cached) =>
            cached || caches.match(OFFLINE_URL).then((fallback) => fallback || new Response('Offline'))
          )
        )
    );
    return;
  }

  // Static assets: cache first, then network, then offline fallback.
  event.respondWith(
    caches.match(event.request).then((cached) => {
      if (cached) {
        // Refresh cache in the background
        fetch(event.request)
          .then((response) => {
            if (response && response.status === 200) {
              caches.open(CACHE_NAME).then((cache) => cache.put(event.request, response.clone()));
            }
          })
          .catch(() => {});
        return cached;
      }

      return fetch(event.request)
        .then((response) => {
          if (response && response.status === 200) {
            const clone = response.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(event.request, clone));
          }
          return response;
        })
        .catch(() => {
          if (isNavigation) {
            return caches.match(OFFLINE_URL).then((fallback) => fallback || new Response('Offline'));
          }
          return new Response('Network unavailable', { status: 503, statusText: 'Service Unavailable' });
        });
    })
  );
});

// ─── Push Notifications ────────────────────────────────────────────────
self.addEventListener('push', (event) => {
  let payload = { title: 'ForgeCircle', body: 'You have a new notification' };
  try {
    if (event.data) {
      payload = event.data.json();
    }
  } catch (err) {
    if (event.data) {
      payload.body = event.data.text();
    }
  }

  const options = {
    body: payload.body,
    icon: '/logo.jpeg',
    badge: '/favicon.svg',
    data: payload.data || { url: '/' },
    requireInteraction: payload.requireInteraction || false,
    actions: payload.actions || [],
  };

  event.waitUntil(
    self.registration.showNotification(payload.title, options)
  );
});

// ─── Notification Click ────────────────────────────────────────────────
self.addEventListener('notificationclick', (event) => {
  event.notification.close();

  const targetUrl = (event.notification.data && event.notification.data.url) || '/';

  event.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientList) => {
      // Focus an existing window if one is open
      for (const client of clientList) {
        if (client.url.includes(targetUrl) && 'focus' in client) {
          return client.focus();
        }
      }
      // Open a new window
      if (self.clients.openWindow) {
        return self.clients.openWindow(targetUrl);
      }
    })
  );
});

// ─── Push Subscription Change ──────────────────────────────────────────
self.addEventListener('pushsubscriptionchange', (event) => {
  // Re-subscribe when the subscription expires or changes
  event.waitUntil(
    self.registration.pushManager.getSubscription().then((subscription) => {
      if (!subscription) {
        // No active subscription — the app will re-subscribe on next login
        return;
      }
      // Notify the app that the subscription changed (app will sync with server)
      return self.clients.matchAll().then((clients) => {
        clients.forEach((client) => {
          client.postMessage({ type: 'push-subscription-changed', subscription });
        });
      });
    })
  );
});

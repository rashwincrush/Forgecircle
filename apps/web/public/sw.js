/* ForgeCircle PWA service worker — manual, no build-time precache manifest */

const CACHE_NAME = 'forgecircle-pwa-v1';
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

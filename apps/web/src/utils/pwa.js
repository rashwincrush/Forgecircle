/**
 * PWA utilities: service worker registration and install prompt handling.
 */

const SW_PATH = '/sw.js';

/**
 * Registers the ForgeCircle service worker.
 * Call once from the app entry point.
 */
export async function registerServiceWorker() {
  if (!('serviceWorker' in navigator)) return;

  try {
    const registration = await navigator.serviceWorker.register(SW_PATH);
    registration.addEventListener('updatefound', () => {
      const newWorker = registration.installing;
      if (newWorker) {
        newWorker.addEventListener('statechange', () => {
          if (newWorker.state === 'installed' && navigator.serviceWorker.controller) {
            // New version waiting; could prompt user to refresh here.
            window.dispatchEvent(new CustomEvent('fc-sw-update-available'));
          }
        });
      }
    });
  } catch (err) {
    // Service worker registration is best-effort; don't block app launch.
    if (process.env.NODE_ENV === 'development') {
      // eslint-disable-next-line no-console
      console.warn('[PWA] Service worker registration failed:', err);
    }
  }
}

/**
 * Helper to hook into the `beforeinstallprompt` event and expose the prompt.
 */
export function createInstallPromptState() {
  let deferredPrompt = null;
  let isInstallable = false;

  const listeners = new Set();

  function onBeforeInstallPrompt(event) {
    event.preventDefault();
    deferredPrompt = event;
    isInstallable = true;
    listeners.forEach((cb) => cb({ isInstallable: true }));
  }

  function onAppInstalled() {
    deferredPrompt = null;
    isInstallable = false;
    listeners.forEach((cb) => cb({ isInstallable: false }));
  }

  window.addEventListener('beforeinstallprompt', onBeforeInstallPrompt);
  window.addEventListener('appinstalled', onAppInstalled);

  return {
    get isInstallable() {
      return isInstallable;
    },
    subscribe(callback) {
      listeners.add(callback);
      callback({ isInstallable });
      return () => listeners.delete(callback);
    },
    async prompt() {
      if (!deferredPrompt) return false;
      deferredPrompt.prompt();
      const result = await deferredPrompt.userChoice;
      deferredPrompt = null;
      isInstallable = false;
      listeners.forEach((cb) => cb({ isInstallable: false }));
      return result.outcome === 'accepted';
    },
    dispose() {
      window.removeEventListener('beforeinstallprompt', onBeforeInstallPrompt);
      window.removeEventListener('appinstalled', onAppInstalled);
      listeners.clear();
    },
  };
}

let installPromptState = null;

/**
 * Returns a singleton install prompt state.
 */
export function getInstallPromptState() {
  if (!installPromptState) {
    installPromptState = createInstallPromptState();
  }
  return installPromptState;
}

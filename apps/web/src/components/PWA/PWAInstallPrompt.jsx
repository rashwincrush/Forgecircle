import React, { useEffect, useState } from 'react';
import { Download, X } from 'lucide-react';
import { getInstallPromptState } from '../../utils/pwa';

/**
 * PWA install prompt banner.
 *
 * Listens for the browser's `beforeinstallprompt` event and surfaces a
 * dismissible banner so users can install ForgeCircle to their home screen.
 */
export default function PWAInstallPrompt() {
  const [isInstallable, setIsInstallable] = useState(false);
  const [dismissed, setDismissed] = useState(false);

  useEffect(() => {
    const state = getInstallPromptState();
    const unsubscribe = state.subscribe(({ isInstallable: next }) => {
      setIsInstallable(next);
    });

    // Allow the DOM to catch the prompt if it already fired before mount.
    setIsInstallable(state.isInstallable);

    return () => {
      unsubscribe();
    };
  }, []);

  const handleInstall = async () => {
    const accepted = await getInstallPromptState().prompt();
    if (accepted) {
      setDismissed(true);
    }
  };

  if (!isInstallable || dismissed) return null;

  return (
    <div
      role="dialog"
      aria-label="Install ForgeCircle"
      className="fixed bottom-0 left-0 right-0 z-[var(--fc-layer-popover)] border-t border-[var(--fc-border)] bg-[var(--fc-surface)] p-4 shadow-lg"
    >
      <div className="mx-auto flex max-w-4xl items-center justify-between gap-4">
        <div className="flex items-center gap-3">
          <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-[var(--fc-primary-light)] text-[var(--fc-primary)]">
            <Download size={20} aria-hidden="true" />
          </div>
          <div>
            <p className="text-sm font-semibold text-[var(--fc-text-heading)]">
              Install ForgeCircle
            </p>
            <p className="text-xs text-[var(--fc-text-muted)]">
              Add to your home screen for quick access.
            </p>
          </div>
        </div>
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={() => setDismissed(true)}
            className="rounded-md px-3 py-2 text-sm font-medium text-[var(--fc-text-muted)] hover:bg-[var(--fc-surface-alt)]"
            aria-label="Dismiss install prompt"
          >
            <X size={18} />
          </button>
          <button
            type="button"
            onClick={handleInstall}
            className="rounded-md bg-[var(--fc-primary)] px-4 py-2 text-sm font-semibold text-white hover:bg-[var(--fc-primary-hover)]"
          >
            Install
          </button>
        </div>
      </div>
    </div>
  );
}

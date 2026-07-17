import React, { useMemo, useState } from 'react';
import PropTypes from 'prop-types';

export default function ShareProfileModal({ open, onClose, url }) {
  const [copied, setCopied] = useState(false);
  const encodedUrl = useMemo(() => encodeURIComponent(url || ''), [url]);

  if (!open) return null;

  const shareTargets = [
    {
      name: 'WhatsApp',
      href: `https://wa.me/?text=${encodedUrl}`,
      color: 'bg-green-600 hover:bg-green-700',
      style: { background: 'var(--fc-primary)' },
    },
    {
      name: 'LinkedIn',
      href: `https://www.linkedin.com/sharing/share-offsite/?url=${encodedUrl}`,
      color: 'bg-blue-700 hover:bg-blue-800',
    },
    {
      name: 'X (Twitter)',
      href: `https://twitter.com/intent/tweet?url=${encodedUrl}`,
      color: 'bg-black hover:bg-gray-900',
    },
    {
      name: 'Email',
      href: `mailto:?subject=Alumni Profile&body=${encodedUrl}`,
      color: 'bg-indigo-600 hover:bg-indigo-700',
    },
  ];

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(url);
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    } catch (_) {
      // Fallback: allow manual copy
      window.prompt('Copy profile link', url);
    }
  };

  return (
    <div className="fixed inset-0 z-[var(--fc-layer-modal-content)] flex items-center justify-center" data-testid="share-profile-modal">
      <div className="absolute inset-0 bg-black/40" onClick={onClose} aria-hidden="true" />
      <div className="relative z-10 w-full max-w-lg rounded-2xl bg-white shadow-xl">
        <div className="px-6 py-4 border-b">
          <h3 className="text-lg font-semibold">Share Profile</h3>
        </div>
        <div className="p-6 space-y-4">
          <div className="flex items-center gap-2">
            <input
              readOnly
              value={url}
              data-testid="share-url-input"
              className="flex-1 form-input px-3 py-2 rounded border bg-gray-50"
              aria-label="Profile share URL"
            />
            <button onClick={copy} data-testid="share-modal-copy" className="px-3 py-2 rounded text-white" style={{ background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)', borderRadius: 'var(--fc-radius-button)' }}>
              {copied ? 'Copied' : 'Copy'}
            </button>
          </div>
          <div className="grid grid-cols-2 gap-3">
            {shareTargets.map((t) => (
              <a
                key={t.name}
                href={t.href}
                target="_blank"
                rel="noopener noreferrer"
                data-testid={`share-modal-${t.name.toLowerCase().replace(/[()]/g, '').replace(/\s/g, '-')}`}
                className={`px-3 py-2 rounded text-white text-center ${t.color}`}
                style={t.style}
              >
                {t.name}
              </a>
            ))}
          </div>
        </div>
        <div className="px-6 py-4 border-t flex justify-end">
          <button onClick={onClose} data-testid="share-modal-close" className="px-4 py-2 rounded border hover:bg-gray-50">Close</button>
        </div>
      </div>
    </div>
  );
}

ShareProfileModal.propTypes = {
  open: PropTypes.bool.isRequired,
  onClose: PropTypes.func.isRequired,
  url: PropTypes.string.isRequired,
};

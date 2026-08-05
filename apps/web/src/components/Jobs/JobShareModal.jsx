import React, { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import toast from 'react-hot-toast';
import logger from '../../utils/logger';
import { XMarkIcon } from '@heroicons/react/24/outline';

/**
 * JobShareModal — accessible share dialog for a job listing.
 *
 * Features:
 *  - Shareable link display with Copy Link button (clipboard)
 *  - Social share buttons: LinkedIn, Twitter/X, Email
 *  - Share via DM button -> /messages?share=<jobId>
 *  - role="dialog" + aria-modal="true"
 *  - Focus management: focuses dialog on open, returns focus on close
 *  - aria-label="Close" on close button
 *  - Closes on Escape key
 */
export default function JobShareModal({ open, onClose, job }) {
  const dialogRef = useRef(null);
  const closeBtnRef = useRef(null);
  const previouslyFocusedRef = useRef(null);
  const [copied, setCopied] = useState(false);

  const shareUrl = job?.id
    ? `${window.location.origin}/jobs/${job.id}`
    : window.location.href;
  const shareTitle = job?.title
    ? `${job.title}${job.company ? ` at ${job.company}` : ''}`
    : 'Check out this job opportunity';
  const shareText = `Check out this job opportunity: ${shareTitle}`;
  const dmPath = job?.id ? `/messages?share=${encodeURIComponent(job.id)}` : '/messages';

  // Focus management + Escape key handling
  useEffect(() => {
    if (!open) return;

    // Capture the element that had focus before the modal opened
    previouslyFocusedRef.current = document.activeElement;

    // Move focus into the dialog (close button is a safe, interactive target)
    const t = setTimeout(() => {
      closeBtnRef.current?.focus();
    }, 0);

    const handleKeyDown = (e) => {
      if (e.key === 'Escape') {
        e.stopPropagation();
        onClose();
      }
    };
    document.addEventListener('keydown', handleKeyDown);

    // Prevent background scroll while modal is open
    const prevOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';

    return () => {
      clearTimeout(t);
      document.removeEventListener('keydown', handleKeyDown);
      document.body.style.overflow = prevOverflow;
      // Return focus to the trigger that opened the modal
      if (previouslyFocusedRef.current && typeof previouslyFocusedRef.current.focus === 'function') {
        previouslyFocusedRef.current.focus();
      }
    };
  }, [open, onClose]);

  if (!open) return null;

  const handleCopyLink = async () => {
    try {
      await navigator.clipboard.writeText(shareUrl);
      setCopied(true);
      toast.success('Link copied to clipboard!');
      setTimeout(() => setCopied(false), 2000);
    } catch (err) {
      logger.error('Failed to copy share link:', err);
      toast.error('Could not copy link. Please copy it manually.');
    }
  };

  const linkedInUrl = `https://www.linkedin.com/sharing/share-offsite/?url=${encodeURIComponent(shareUrl)}`;
  const twitterUrl = `https://twitter.com/intent/tweet?text=${encodeURIComponent(shareText)}&url=${encodeURIComponent(shareUrl)}`;
  const emailUrl = `mailto:?subject=${encodeURIComponent(shareTitle)}&body=${encodeURIComponent(`${shareText}\n\n${shareUrl}`)}`;

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-50 p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby="job-share-modal-title"
      data-testid="job-share-modal"
    >
      <div
        ref={dialogRef}
        className="bg-white rounded-2xl shadow-xl max-w-md w-full p-6"
      >
        <div className="flex items-start justify-between mb-4">
          <div>
            <h3 id="job-share-modal-title" className="text-lg font-semibold text-gray-900">
              Share this job
            </h3>
            <p className="text-sm text-gray-600 mt-1">
              Spread the word with your network.
            </p>
          </div>
          <button
            ref={closeBtnRef}
            onClick={onClose}
            className="text-gray-400 hover:text-gray-600 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 rounded"
            aria-label="Close"
          >
            <XMarkIcon className="h-5 w-5" />
          </button>
        </div>

        {/* Shareable link + copy */}
        <div className="mb-4">
          <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="job-share-link">
            Shareable link
          </label>
          <div className="flex items-stretch gap-2">
            <input
              id="job-share-link"
              type="text"
              readOnly
              value={shareUrl}
              onClick={(e) => e.currentTarget.select()}
              className="flex-1 rounded-lg border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm px-3 py-2 text-gray-700"
            />
            <button
              type="button"
              onClick={handleCopyLink}
              className="px-4 py-2 text-sm font-medium text-white bg-ocean-600 rounded-lg hover:bg-ocean-700 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
            >
              {copied ? 'Copied!' : 'Copy Link'}
            </button>
          </div>
        </div>

        {/* Social share buttons */}
        <div className="mb-4">
          <p className="text-sm font-medium text-gray-700 mb-2">Share via</p>
          <div className="flex flex-wrap gap-2">
            <a
              href={linkedInUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="px-4 py-2 text-sm font-medium text-white bg-[#475569] rounded-lg hover:opacity-90 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-offset-2 focus-visible:ring-[#475569]"
            >
              LinkedIn
            </a>
            <a
              href={twitterUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="px-4 py-2 text-sm font-medium text-white bg-black rounded-lg hover:opacity-90 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-offset-2 focus-visible:ring-black"
            >
              Twitter / X
            </a>
            <a
              href={emailUrl}
              className="px-4 py-2 text-sm font-medium text-white bg-gray-600 rounded-lg hover:opacity-90 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-offset-2 focus-visible:ring-gray-600"
            >
              Email
            </a>
          </div>
        </div>

        {/* Share via DM */}
        <div className="pt-4 border-t border-gray-200">
          <Link
            to={dmPath}
            className="block w-full text-center px-4 py-2 text-sm font-medium text-ocean-700 bg-ocean-50 rounded-lg hover:bg-ocean-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
          >
            Share via DM
          </Link>
        </div>
      </div>
    </div>
  );
}

import React, { useState, useRef, useEffect } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { ChatBubbleLeftRightIcon, UserPlusIcon, ArrowRightIcon } from '@heroicons/react/24/outline';
import { useAuth } from '../../contexts/AuthContext';
import useGlobalBadges from '../../hooks/useGlobalBadges';

/**
 * MessagesPopover — Header entry point for Messages.
 *
 * Navigation Law (LOCKED):
 *   Header = messages, notifications, profile.
 *   Sidebar = durable modules only.
 *
 * Renders a compact icon button with badge counts for unread messages
 * and pending connection requests. Clicking opens a small popover with
 * two summary rows and a link to the full Messages page.
 *
 * Data layer: reuses useGlobalBadges (Supabase realtime-backed).
 * No new API calls — reads from the same hooks as the Messages page.
 */
export default function MessagesPopover() {
  const { user } = useAuth();
  const { unreadMessages, pendingConnections } = useGlobalBadges(user?.id);
  const [open, setOpen] = useState(false);
  const ref = useRef(null);
  const location = useLocation();

  // Close on route change
  useEffect(() => {
    setOpen(false);
  }, [location.pathname]);

  // Click outside to close
  useEffect(() => {
    if (!open) return;
    const onClick = (e) => {
      if (ref.current && !ref.current.contains(e.target)) setOpen(false);
    };
    const onEscape = (e) => {
      if (e.key === 'Escape') setOpen(false);
    };
    document.addEventListener('click', onClick);
    document.addEventListener('keydown', onEscape);
    return () => {
      document.removeEventListener('click', onClick);
      document.removeEventListener('keydown', onEscape);
    };
  }, [open]);

  const totalBadge = unreadMessages + pendingConnections;

  return (
    <div className="relative" ref={ref}>
      <button
        type="button"
        className="relative p-2 rounded-full hover:bg-gray-100 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary)] focus-visible:ring-offset-2"
        aria-label={`Messages${totalBadge > 0 ? ` (${totalBadge} unread)` : ''}`}
        aria-expanded={open}
        aria-haspopup="menu"
        onClick={() => setOpen((v) => !v)}
      >
        <ChatBubbleLeftRightIcon className="w-6 h-6 text-gray-700" />
        {totalBadge > 0 && totalBadge <= 9 && (
          <span
            className="absolute -top-0.5 -right-0.5 w-2.5 h-2.5 rounded-full bg-[var(--fc-primary)] border-2 border-white shadow-sm"
            aria-hidden
          />
        )}
        {totalBadge >= 10 && (
          <span className="absolute -top-0.5 -right-0.5 min-w-[18px] h-[18px] px-1 rounded-full bg-[var(--fc-primary)] text-white text-[10px] leading-[18px] text-center shadow-sm">
            {totalBadge}
          </span>
        )}
      </button>

      {open && (
        <div
          className="absolute right-0 top-full mt-1 w-72 max-w-[90vw] bg-white rounded-lg shadow-lg z-[var(--fc-layer-popover)] border border-gray-200"
          role="menu"
          aria-label="Messages menu"
        >
          <div className="px-4 py-3 border-b border-gray-200">
            <p className="text-sm font-semibold text-gray-900">Messages</p>
          </div>

          <div className="py-1">
            {/* Unread Messages */}
            <Link
              to="/messages"
              onClick={() => setOpen(false)}
              className="flex items-center gap-3 px-4 py-2.5 text-sm text-gray-700 hover:bg-gray-100 min-h-[44px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
              role="menuitem"
            >
              <ChatBubbleLeftRightIcon className="w-5 h-5 text-gray-400 flex-shrink-0" />
              <div className="flex-1 min-w-0">
                <p className="font-medium text-gray-900">Messages</p>
                <p className="text-xs text-gray-500">
                  {unreadMessages > 0
                    ? `${unreadMessages} unread`
                    : 'No unread messages'}
                </p>
              </div>
              {unreadMessages > 0 && (
                <span className="text-xs font-semibold text-white bg-[var(--fc-primary)] rounded-full px-2 py-0.5 min-w-[20px] text-center">
                  {unreadMessages}
                </span>
              )}
            </Link>

            {/* Connection Requests — FC-UI-15: deep-link to Directory/My Connections */}
            <Link
              to="/directory"
              onClick={() => setOpen(false)}
              className="flex items-center gap-3 px-4 py-2.5 text-sm text-gray-700 hover:bg-gray-100 min-h-[44px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
              role="menuitem"
            >
              <UserPlusIcon className="w-5 h-5 text-gray-400 flex-shrink-0" />
              <div className="flex-1 min-w-0">
                <p className="font-medium text-gray-900">Connection Requests</p>
                <p className="text-xs text-gray-500">
                  {pendingConnections > 0
                    ? `${pendingConnections} pending`
                    : 'No pending requests — browse the Directory to connect'}
                </p>
              </div>
              {pendingConnections > 0 && (
                <span className="text-xs font-semibold text-white bg-[var(--fc-accent)] rounded-full px-2 py-0.5 min-w-[20px] text-center">
                  {pendingConnections}
                </span>
              )}
            </Link>
          </div>

          {/* Footer: Open full Messages */}
          <div className="border-t border-gray-200">
            <Link
              to="/messages"
              onClick={() => setOpen(false)}
              className="flex items-center justify-center gap-1.5 px-4 py-2.5 text-sm font-medium text-[var(--fc-primary)] hover:bg-gray-50 min-h-[44px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
              role="menuitem"
            >
              Open Messages
              <ArrowRightIcon className="w-4 h-4" />
            </Link>
          </div>
        </div>
      )}
    </div>
  );
}

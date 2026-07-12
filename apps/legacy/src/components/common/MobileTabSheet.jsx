import React, { useState, useEffect, useRef } from 'react';
import { ChevronDown, X } from 'lucide-react';

/**
 * MobileTabSheet — Reusable mobile tab switcher.
 *
 * On desktop (md+): renders nothing (the host page's normal tab bar shows).
 * On mobile (<md): renders a compact active-tab trigger that opens a
 * bottom sheet with all tabs as large touch-friendly list items.
 *
 * Usage in a host page:
 *   <div className="md:hidden">
 *     <MobileTabSheet
 *       tabs={[
 *         { key: 'posts',    label: 'Posts',         icon: <MessageSquare className="w-5 h-5" /> },
 *         { key: 'members',  label: 'Members',       icon: <Users className="w-5 h-5" />, badge: 42 },
 *         ...
 *       ]}
 *       activeKey={activeTab}
 *       onChange={(key) => setActiveTab(key)}
 *       title="Group Menu"
 *     />
 *   </div>
 *   <div className="hidden md:block">
 *     …existing desktop tab bar…
 *   </div>
 */
const MobileTabSheet = ({ tabs, activeKey, onChange, title = 'Menu' }) => {
  const [open, setOpen] = useState(false);
  const sheetRef = useRef(null);
  const triggerRef = useRef(null);

  const activeTab = tabs.find((t) => t.key === activeKey) || tabs[0];

  // Close on Escape, back-drop tap, or route change
  useEffect(() => {
    if (!open) return;
    const onKey = (e) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        setOpen(false);
        triggerRef.current?.focus();
      }
    };
    const onClick = (e) => {
      if (sheetRef.current && !sheetRef.current.contains(e.target)) {
        setOpen(false);
      }
    };
    document.addEventListener('keydown', onKey);
    document.addEventListener('mousedown', onClick);
    return () => {
      document.removeEventListener('keydown', onKey);
      document.removeEventListener('mousedown', onClick);
    };
  }, [open]);

  // Lock body scroll when open
  useEffect(() => {
    if (open) {
      const prev = document.body.style.overflow;
      document.body.style.overflow = 'hidden';
      return () => {
        document.body.style.overflow = prev;
      };
    }
  }, [open]);

  const handleSelect = (key) => {
    onChange(key);
    setOpen(false);
    triggerRef.current?.focus();
  };

  return (
    <>
      {/* Mobile trigger — compact, premium pill */}
      <div className="flex items-center justify-between px-4 py-2 bg-white border-b border-gray-100">
        <button
          ref={triggerRef}
          onClick={() => setOpen((s) => !s)}
          aria-expanded={open}
          aria-haspopup="menu"
          aria-label={`${title}. Current: ${activeTab?.label}. Tap to switch.`}
          className="flex items-center gap-2 px-3 py-2 rounded-full bg-gray-50 border border-gray-200 text-gray-900 text-sm font-semibold active:bg-gray-100 transition-colors min-h-[44px]"
        >
          {activeTab?.icon && (
            <span className="text-gray-500">{activeTab.icon}</span>
          )}
          <span>{activeTab?.label}</span>
          <ChevronDown
            className={`w-4 h-4 text-gray-400 transition-transform ${open ? 'rotate-180' : ''}`}
            aria-hidden="true"
          />
        </button>

        {/* Optional badge count on the right if active tab has one */}
        {activeTab?.badge !== undefined && (
          <span className="px-2.5 py-1 bg-blue-100 text-blue-700 rounded-full text-xs font-bold">
            {activeTab.badge}
          </span>
        )}
      </div>

      {/* Bottom sheet */}
      {open && (
        <div
          className="fixed inset-0 z-[var(--fc-layer-drawer)] flex flex-col justify-end"
          role="dialog"
          aria-modal="true"
          aria-label={title}
        >
          {/* Backdrop */}
          <div className="absolute inset-0 bg-black/40 backdrop-blur-[2px]" />

          {/* Sheet panel */}
          <div
            ref={sheetRef}
            className="relative bg-white rounded-t-2xl shadow-2xl max-h-[70vh] overflow-hidden animate-slide-up"
          >
            {/* Drag handle */}
            <div className="flex justify-center pt-3 pb-1">
              <div className="w-10 h-1.5 bg-gray-300 rounded-full" />
            </div>

            {/* Header */}
            <div className="flex items-center justify-between px-5 pb-3 border-b border-gray-100">
              <h3 className="text-base font-bold text-gray-900">{title}</h3>
              <button
                onClick={() => {
                  setOpen(false);
                  triggerRef.current?.focus();
                }}
                aria-label="Close menu"
                className="p-2 rounded-full hover:bg-gray-100 active:bg-gray-200 transition-colors min-h-[44px] min-w-[44px] flex items-center justify-center"
              >
                <X className="w-5 h-5 text-gray-500" />
              </button>
            </div>

            {/* Tab list */}
            <nav
              className="overflow-y-auto px-2 py-2 space-y-1"
              role="menu"
              aria-label={title}
            >
              {tabs.map((tab) => {
                const isActive = tab.key === activeKey;
                return (
                  <button
                    key={tab.key}
                    role="menuitem"
                    onClick={() => handleSelect(tab.key)}
                    className={`w-full flex items-center gap-3 px-4 py-3.5 rounded-xl text-left text-sm font-semibold transition-colors min-h-[52px] ${
                      isActive
                        ? 'bg-blue-50 text-blue-700 ring-1 ring-blue-200'
                        : 'text-gray-700 hover:bg-gray-50 active:bg-gray-100'
                    }`}
                  >
                    {tab.icon && (
                      <span
                        className={`flex-shrink-0 ${
                          isActive ? 'text-blue-600' : 'text-gray-400'
                        }`}
                      >
                        {tab.icon}
                      </span>
                    )}
                    <span className="flex-1">{tab.label}</span>
                    {tab.badge !== undefined && (
                      <span
                        className={`px-2 py-0.5 rounded-full text-xs font-bold ${
                          isActive
                            ? 'bg-blue-200 text-blue-800'
                            : 'bg-gray-100 text-gray-600'
                        }`}
                      >
                        {tab.badge}
                      </span>
                    )}
                    {isActive && (
                      <span className="w-2 h-2 rounded-full bg-blue-500 flex-shrink-0" aria-hidden="true" />
                    )}
                  </button>
                );
              })}
            </nav>

            {/* Safe area spacer for iOS home indicator */}
            <div className="h-[env(safe-area-inset-bottom)]" />
          </div>
        </div>
      )}
    </>
  );
};

export default MobileTabSheet;

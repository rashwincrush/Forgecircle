import React, { useEffect, useState } from 'react';
import PropTypes from 'prop-types';

/**
 * ProfileTabNav — sticky scroll-spy tab navigation for the alumni profile page.
 *
 * Tabs are derived from the `tabs` prop (array of { key, label }).
 * Active tab is determined by IntersectionObserver watching section elements.
 * Clicking a tab scrolls the corresponding section into view.
 */
export default function ProfileTabNav({ tabs, sectionRefs }) {
  const [activeKey, setActiveKey] = useState(tabs[0]?.key || '');

  useEffect(() => {
    if (!tabs.length || !sectionRefs.current) return;

    const observer = new IntersectionObserver(
      (entries) => {
        // Pick the entry closest to the top that is intersecting
        const visible = entries
          .filter((e) => e.isIntersecting)
          .sort((a, b) => a.boundingClientRect.top - b.boundingClientRect.top);
        if (visible.length > 0) {
          const key = visible[0].target.dataset.sectionKey;
          if (key) setActiveKey(key);
        }
      },
      {
        // Trigger when section top is within 120px-400px of viewport top
        rootMargin: '-120px 0px -60% 0px',
        threshold: 0,
      }
    );

    // Observe each section element
    tabs.forEach((tab) => {
      const el = sectionRefs.current[tab.key];
      if (el) {
        el.dataset.sectionKey = tab.key;
        observer.observe(el);
      }
    });

    return () => observer.disconnect();
  }, [tabs, sectionRefs]);

  const handleTabClick = (key) => {
    const el = sectionRefs.current?.[key];
    if (el) {
      el.scrollIntoView({ behavior: 'smooth', block: 'start' });
      setActiveKey(key);
    }
  };

  return (
    <div
      className="sticky top-0 z-20 -mx-6 px-6 sm:-mx-8 sm:px-8 py-3 mb-2"
      style={{
        background: 'var(--fc-surface)',
        borderBottom: '1px solid var(--fc-border)',
      }}
    >
      <nav className="flex gap-1 overflow-x-auto scrollbar-hide" aria-label="Profile sections">
        {tabs.map((tab) => {
          const isActive = activeKey === tab.key;
          return (
            <button
              key={tab.key}
              type="button"
              onClick={() => handleTabClick(tab.key)}
              className="px-4 py-2 text-sm font-medium whitespace-nowrap rounded-lg transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500"
              style={{
                background: isActive ? 'var(--fc-primary-soft)' : 'transparent',
                color: isActive ? 'var(--fc-primary-text)' : 'var(--fc-text-muted)',
                fontWeight: isActive ? 600 : 500,
              }}
              aria-current={isActive ? 'true' : undefined}
            >
              {tab.label}
            </button>
          );
        })}
      </nav>
    </div>
  );
}

ProfileTabNav.propTypes = {
  tabs: PropTypes.arrayOf(
    PropTypes.shape({ key: PropTypes.string.isRequired, label: PropTypes.string.isRequired })
  ).isRequired,
  sectionRefs: PropTypes.shape({ current: PropTypes.object }).isRequired,
};

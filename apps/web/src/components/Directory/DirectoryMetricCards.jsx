import React, { memo } from 'react';
import PropTypes from 'prop-types';

/**
 * DirectoryMetricCards — ForgeCircle brand metric cards.
 * Uses ForgeCircle brand design tokens (var(--fc-*)).
 * Soft border/shadow, large heading number, small uppercase label, sub-text.
 * No gradient backgrounds, no icons.
 */
function DirectoryMetricCards({ peopleShown, connections, mentorsAvailable, pending, loading }) {
  const cards = [
    { key: 'profiles', label: 'Visible profiles', value: peopleShown, sub: 'Matching filters' },
    { key: 'connections', label: 'My connections', value: connections, sub: 'Can message' },
    { key: 'mentors', label: 'Mentors available', value: mentorsAvailable, sub: 'Approved mentors' },
    { key: 'pending', label: 'Pending requests', value: pending, sub: 'Requests waiting' },
  ];

  return (
    <div className="grid grid-cols-2 gap-4 lg:grid-cols-4" data-testid="directory-metrics">
      {cards.map((card) => (
        <div
          key={card.key}
          className="p-5 transition-all duration-200"
          style={{
            background: 'var(--fc-surface)',
            border: '1px solid var(--fc-border)',
            borderRadius: 'var(--fc-radius-card)',
            boxShadow: 'var(--fc-shadow-card)',
          }}
          onMouseEnter={(e) => {
            e.currentTarget.style.boxShadow = 'var(--fc-shadow-elevated)';
            e.currentTarget.style.borderColor = 'var(--fc-text-light)';
          }}
          onMouseLeave={(e) => {
            e.currentTarget.style.boxShadow = 'var(--fc-shadow-card)';
            e.currentTarget.style.borderColor = 'var(--fc-border)';
          }}
          data-testid={`directory-metric-${card.key}`}
        >
          <div
            className="text-[11px] font-semibold uppercase tracking-[0.14em]"
            style={{ color: 'var(--fc-text-muted)' }}
          >
            {card.label}
          </div>
          {loading ? (
            <div
              className="mt-2.5 h-8 w-16 rounded-md animate-pulse"
              style={{ background: 'var(--fc-gray-pill)' }}
              aria-hidden="true"
            />
          ) : (
            <div
              className="mt-2.5 text-3xl font-bold tracking-tight"
              style={{ color: 'var(--fc-text-heading)' }}
              data-testid={`directory-metric-${card.key}-value`}
            >
              {card.value}
            </div>
          )}
          <div className="mt-1 text-xs" style={{ color: 'var(--fc-text-light)' }}>{card.sub}</div>
        </div>
      ))}
    </div>
  );
}

DirectoryMetricCards.propTypes = {
  peopleShown: PropTypes.number,
  connections: PropTypes.number,
  mentorsAvailable: PropTypes.number,
  pending: PropTypes.number,
  loading: PropTypes.bool,
};

DirectoryMetricCards.defaultProps = {
  peopleShown: 0,
  connections: 0,
  mentorsAvailable: 0,
  pending: 0,
  loading: false,
};

export default memo(DirectoryMetricCards);

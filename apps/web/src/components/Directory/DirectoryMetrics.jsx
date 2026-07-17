import React, { memo } from 'react';
import PropTypes from 'prop-types';
import {
  UsersIcon,
  UserGroupIcon,
  ClockIcon,
  AcademicCapIcon,
} from '@heroicons/react/24/outline';

/**
 * DirectoryMetrics — Premium metric cards row for the Alumni Network Directory.
 * Shows network stats: People shown, Connections, Pending, Mentors.
 *
 * Data is passed from DirectoryPage using existing useRoleCounts + connection counts.
 * No new backend queries are introduced.
 */
function DirectoryMetrics({ peopleShown, connections, pending, mentors, loading }) {
  const cards = [
    {
      key: 'people',
      label: 'People shown',
      value: peopleShown,
      icon: UsersIcon,
      iconBg: 'var(--fc-primary-soft)',
      iconColor: 'var(--fc-primary)',
      ring: 'ring-ocean-100',
    },
    {
      key: 'connections',
      label: 'Connections',
      value: connections,
      icon: UserGroupIcon,
      iconBg: 'var(--fc-primary-soft)',
      iconColor: 'var(--fc-primary)',
      ring: 'ring-opacity-10',
    },
    {
      key: 'pending',
      label: 'Pending',
      value: pending,
      icon: ClockIcon,
      iconBg: 'var(--fc-accent-soft)',
      iconColor: 'var(--fc-accent)',
      ring: 'ring-opacity-10',
    },
    {
      key: 'mentors',
      label: 'Mentors',
      value: mentors,
      icon: AcademicCapIcon,
      iconBg: 'var(--fc-primary-soft)',
      iconColor: 'var(--fc-primary)',
      ring: 'ring-opacity-10',
    },
  ];

  return (
    <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-4" data-testid="directory-metrics">
      {cards.map((card) => {
        const Icon = card.icon;
        return (
          <div
            key={card.key}
            className={`relative overflow-hidden rounded-xl border bg-white p-4 sm:p-5 shadow-sm ring-1 ${card.ring} transition-all duration-200 hover:shadow-md`}
            style={{ borderColor: 'var(--fc-border)' }}
            data-testid={`directory-metric-${card.key}`}
          >
            <div className="flex items-center justify-between gap-3">
              <div className="min-w-0">
                <p className="text-xs font-medium uppercase tracking-wide truncate" style={{ color: 'var(--fc-text-muted)' }}>
                  {card.label}
                </p>
                {loading ? (
                  <div className="mt-1.5 h-7 w-16 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} aria-hidden="true" />
                ) : (
                  <p className="mt-1 text-2xl font-bold tabular-nums" style={{ color: 'var(--fc-text-heading)' }} data-testid={`directory-metric-${card.key}-value`}>
                    {card.value}
                  </p>
                )}
              </div>
              <div className="flex-shrink-0 inline-flex h-10 w-10 items-center justify-center rounded-lg" style={{ background: card.iconBg }}>
                <Icon className="h-5 w-5" style={{ color: card.iconColor }} aria-hidden="true" />
              </div>
            </div>
          </div>
        );
      })}
    </div>
  );
}

DirectoryMetrics.propTypes = {
  peopleShown: PropTypes.number,
  connections: PropTypes.number,
  pending: PropTypes.number,
  mentors: PropTypes.number,
  loading: PropTypes.bool,
};

DirectoryMetrics.defaultProps = {
  peopleShown: 0,
  connections: 0,
  pending: 0,
  mentors: 0,
  loading: false,
};

export default memo(DirectoryMetrics);

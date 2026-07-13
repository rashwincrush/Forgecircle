import React, { memo, useMemo } from 'react';
import PropTypes from 'prop-types';
import { StarIcon } from '@heroicons/react/24/outline';

/**
 * DirectoryFilterPanel — Penpot-style white filter card.
 * Uses checkbox-style filters with collapsible <details> sections,
 * NOT text input boxes.
 *
 * Facet values are derived from the loaded profile dataset so they
 * always reflect real backend data. No hardcoded mock facets.
 */
function DirectoryFilterPanel({
  filters,
  onFilterChange,
  onClearAll,
  profiles,
  mentorCount,
  className = '',
}) {
  // Derive facet values from the loaded profiles
  const facets = useMemo(() => {
    const batchYears = new Set();
    const locations = new Set();
    const departments = new Set();
    const degrees = new Set();

    (profiles || []).forEach((p) => {
      const raw = p._raw || p;
      const year = raw.graduation_year ?? raw.batch_year ?? raw.batch ?? null;
      if (year) batchYears.add(String(year));

      const loc = [raw.location, raw.location_city, raw.location_country]
        .filter(Boolean)
        .join(', ')
        .trim();
      if (loc) locations.add(loc);

      const dept = raw.department || raw.degree_department || null;
      if (dept) departments.add(String(dept));

      const degree = raw.degree_program || raw.degree || null;
      if (degree) degrees.add(String(degree));
    });

    return {
      batchYears: Array.from(batchYears).sort((a, b) => Number(b) - Number(a)).slice(0, 8),
      locations: Array.from(locations).sort().slice(0, 8),
      departments: Array.from(departments).sort().slice(0, 6),
      degrees: Array.from(degrees).sort().slice(0, 6),
    };
  }, [profiles]);

  const hasActiveFilters =
    filters.mentorsOnly ||
    filters.connectionState ||
    (filters.batchYears && filters.batchYears.length > 0) ||
    (filters.locations && filters.locations.length > 0) ||
    (filters.departments && filters.departments.length > 0) ||
    (filters.degrees && filters.degrees.length > 0);

  const toggleArrayFilter = (key, value) => {
    const current = filters[key] || [];
    const next = current.includes(value)
      ? current.filter((v) => v !== value)
      : [...current, value];
    onFilterChange(key, next);
  };

  const checkboxCls = 'h-4 w-4 rounded cursor-pointer transition-colors';
  const checkboxStyle = { borderColor: 'var(--fc-border)', accentColor: 'var(--fc-primary)' };
  const labelCls = 'flex cursor-pointer items-center gap-2 text-sm transition-colors py-0.5';

  const renderCheckboxSection = (title, key, options) => {
    if (!options || options.length === 0) return null;
    return (
      <details className="border-b group" style={{ borderColor: 'var(--fc-divider)' }} open>
        <summary className="flex cursor-pointer list-none items-center justify-between p-4 transition-colors" style={{ background: 'var(--fc-surface-soft)' }}>
          <span className="text-sm font-medium" style={{ color: 'var(--fc-text-heading)' }}>{title}</span>
          <svg className="h-4 w-4 transition-transform group-open:rotate-180" style={{ color: 'var(--fc-text-light)' }} fill="none" stroke="currentColor" strokeWidth="2" viewBox="0 0 24 24">
            <path strokeLinecap="round" strokeLinejoin="round" d="M19 9l-7 7-7-7" />
          </svg>
        </summary>
        <div className="space-y-1 px-4 pb-4 pt-1">
          {options.map((opt) => {
            const checked = (filters[key] || []).includes(opt);
            return (
              <label key={opt} className={labelCls} style={{ color: 'var(--fc-text-body)' }} onMouseEnter={(e) => { e.currentTarget.style.color = 'var(--fc-text-heading)'; }} onMouseLeave={(e) => { e.currentTarget.style.color = 'var(--fc-text-body)'; }}>
                <input
                  type="checkbox"
                  className={checkboxCls}
                  style={checkboxStyle}
                  checked={checked}
                  onChange={() => toggleArrayFilter(key, opt)}
                  aria-label={`${title}: ${opt}`}
                />
                <span className="truncate">{opt}</span>
              </label>
            );
          })}
        </div>
      </details>
    );
  };

  return (
    <div
      className={className}
      style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', boxShadow: 'var(--fc-shadow-card)' }}
      data-testid="directory-filters-panel"
    >
      {/* Header */}
      <div className="border-b p-4" style={{ borderColor: 'var(--fc-divider)' }}>
        <div className="flex items-center justify-between">
          <h2 className="text-sm font-semibold" style={{ color: 'var(--fc-text-heading)' }}>Filters</h2>
          {hasActiveFilters && (
            <button
              type="button"
              onClick={onClearAll}
              data-testid="filter-clear-all"
              className="text-xs font-semibold transition-colors"
              style={{ color: 'var(--fc-primary)' }}
            >
              Clear all
            </button>
          )}
        </div>
      </div>

      {/* Mentors only toggle */}
      <div className="border-b p-4" style={{ borderColor: 'var(--fc-divider)' }}>
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-2">
            <StarIcon className="h-4 w-4 text-neutral-700" aria-hidden="true" />
            <span className="text-sm" style={{ color: 'var(--fc-text-heading)' }}>Mentors only</span>
            {mentorCount > 0 && (
              <span className="text-xs text-neutral-600 font-medium">({mentorCount})</span>
            )}
          </div>
          <button
            type="button"
            role="switch"
            aria-checked={filters.mentorsOnly || false}
            data-testid="filter-mentors-only"
            onClick={() => onFilterChange('mentorsOnly', !filters.mentorsOnly)}
            className="relative h-6 w-11 rounded-full transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
            style={filters.mentorsOnly ? { background: 'var(--fc-primary)' } : { background: 'var(--fc-gray-pill)' }}
            aria-label="Toggle mentors only filter"
          >
            <span
              className={`absolute left-0.5 top-0.5 h-5 w-5 rounded-full bg-white shadow-sm transition-transform ${
                filters.mentorsOnly ? 'translate-x-5' : 'translate-x-0'
              }`}
            />
          </button>
        </div>
      </div>

      {/* Batch Year checkboxes */}
      {renderCheckboxSection('Batch Year', 'batchYears', facets.batchYears)}

      {/* Location checkboxes */}
      {renderCheckboxSection('Location', 'locations', facets.locations)}

      {/* Department checkboxes */}
      {renderCheckboxSection('Department', 'departments', facets.departments)}

      {/* Degree checkboxes */}
      {renderCheckboxSection('Degree', 'degrees', facets.degrees)}

      {/* Connection state filter */}
      <div className="border-b p-4" style={{ borderColor: 'var(--fc-divider)' }}>
        <label htmlFor="connectionStateFilter" className="block text-sm font-medium mb-2" style={{ color: 'var(--fc-text-heading)' }}>
          Connection state
        </label>
        <select
          id="connectionStateFilter"
          value={filters.connectionState || ''}
          onChange={(e) => onFilterChange('connectionState', e.target.value)}
          className="w-full px-3 py-2 text-sm transition-all focus:outline-none"
          style={{
            background: 'var(--fc-surface)',
            border: '1px solid var(--fc-border)',
            borderRadius: 'var(--fc-radius-button)',
            color: 'var(--fc-text-heading)',
          }}
          aria-label="Filter by connection state"
          data-testid="filter-connection-state"
        >
          <option value="">Any state</option>
          <option value="connected">Connected</option>
          <option value="open">Open to connect</option>
          <option value="incoming">Incoming request</option>
          <option value="sent">Request sent</option>
        </select>
      </div>
    </div>
  );
}

DirectoryFilterPanel.propTypes = {
  filters: PropTypes.shape({
    mentorsOnly: PropTypes.bool,
    batchYears: PropTypes.array,
    locations: PropTypes.array,
    departments: PropTypes.array,
    degrees: PropTypes.array,
    connectionState: PropTypes.string,
  }).isRequired,
  onFilterChange: PropTypes.func.isRequired,
  onClearAll: PropTypes.func.isRequired,
  profiles: PropTypes.array,
  mentorCount: PropTypes.number,
  className: PropTypes.string,
};

DirectoryFilterPanel.defaultProps = {
  profiles: [],
  mentorCount: 0,
  className: '',
};

export default memo(DirectoryFilterPanel);

import React, { memo } from 'react';
import PropTypes from 'prop-types';
import { StarIcon } from '@heroicons/react/24/outline';

/**
 * DirectoryFilters — White filter card that sits INSIDE the main content area
 * (not the app sidebar). On desktop it is a persistent left column.
 * On tablet/mobile it is rendered inside the existing slide-in drawer.
 *
 * Filters:
 *  - Mentors only (toggle)
 *  - Batch year (number input)
 *  - Location (text input)
 *  - Department (text input)
 *  - Degree (text input)
 *  - Designation / role (text input)
 *  - Company (text input)
 *
 * All filter values are controlled by DirectoryPage state.
 * No new backend queries — mentors-only uses the approvedMentorIds set
 * fetched from the existing `mentors` table pattern.
 */
function DirectoryFilters({
  filters,
  onFilterChange,
  onClearAll,
  mentorCount,
  className = '',
}) {
  const inputCls =
    'w-full min-h-[40px] rounded-lg border py-2 px-3 text-sm shadow-sm transition-colors focus-visible:outline-none';

  const labelCls = 'block text-xs font-semibold uppercase tracking-wide mb-1.5';

  const inputStyle = {
    background: 'var(--fc-surface)',
    border: '1px solid var(--fc-border)',
    borderRadius: 'var(--fc-radius-button)',
    color: 'var(--fc-text-heading)',
  };

  const handleInputFocus = (e) => {
    e.target.style.borderColor = 'var(--fc-primary)';
  };

  const handleInputBlur = (e) => {
    e.target.style.borderColor = 'var(--fc-border)';
  };

  const hasActiveFilters =
    filters.mentorsOnly ||
    filters.graduation_year ||
    filters.department ||
    filters.degree_program ||
    filters.current_job_title ||
    filters.company ||
    filters.location;

  return (
    <div
      className={`rounded-xl border shadow-sm overflow-hidden ${className}`}
      data-testid="directory-filters-panel"
    >
      {/* Header */}
      <div className="flex items-center justify-between px-4 py-3 border-b" style={{ borderColor: 'var(--fc-divider)', background: 'var(--fc-surface-soft)' }}>
        <h3 className="text-sm font-bold flex items-center gap-2" style={{ color: 'var(--fc-text-heading)' }}>
          <svg className="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" aria-hidden="true" style={{ color: 'var(--fc-primary)' }}>
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 3c.75 0 1.5.75 1.5 1.5V6m0 0V4.5C13.5 3.75 14.25 3 15 3s1.5.75 1.5 1.5V6m-6 0V4.5C10.5 3.75 11.25 3 12 3M6 6h12M6 6v12a2 2 0 002 2h8a2 2 0 002-2V6M6 6H4m16 0h2" />
          </svg>
          Filters
        </h3>
        {hasActiveFilters && (
          <button
            type="button"
            onClick={onClearAll}
            data-testid="filter-clear-all"
            className="text-xs font-medium hover:underline transition-colors"
            style={{ color: 'var(--fc-primary)' }}
            aria-label="Clear all filters"
          >
            Clear all
          </button>
        )}
      </div>

      {/* Body */}
      <div className="p-4 space-y-4 max-h-[calc(100vh-320px)] overflow-y-auto">
        {/* Mentors only toggle */}
        <div className="flex items-center justify-between rounded-lg border px-3 py-2.5" style={{ borderColor: 'var(--fc-border)', background: 'linear-gradient(to right, rgba(136, 58, 226, 0.05), transparent)' }}>
          <div className="flex items-center gap-2">
            <StarIcon className="h-4 w-4 text-purple-500" aria-hidden="true" />
            <div>
              <label htmlFor="filter-mentors-only" className="text-sm font-semibold cursor-pointer" style={{ color: 'var(--fc-text-body)' }}>
                Mentors only
              </label>
              {mentorCount > 0 && (
                <span className="ml-1.5 text-xs text-purple-600 font-medium">({mentorCount})</span>
              )}
            </div>
          </div>
          <button
            id="filter-mentors-only"
            type="button"
            role="switch"
            aria-checked={filters.mentorsOnly || false}
            data-testid="filter-mentors-only"
            onClick={() => onFilterChange('mentorsOnly', !filters.mentorsOnly)}
            className={`relative inline-flex h-6 w-11 flex-shrink-0 cursor-pointer rounded-full border-2 border-transparent transition-colors duration-200 ease-in-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-offset-2 ${
              filters.mentorsOnly ? 'bg-purple-500' : ''
            }`}
            style={!filters.mentorsOnly ? { background: 'var(--fc-gray-pill)' } : undefined}
            aria-label="Toggle mentors only filter"
          >
            <span
              className={`pointer-events-none inline-block h-5 w-5 transform rounded-full bg-white shadow ring-0 transition duration-200 ease-in-out ${
                filters.mentorsOnly ? 'translate-x-5' : 'translate-x-0'
              }`}
            />
          </button>
        </div>

        {/* Batch Year */}
        <div>
          <label className={labelCls} htmlFor="filter-graduation-year" style={{ color: 'var(--fc-text-muted)' }}>Batch year</label>
          <input
            id="filter-graduation-year"
            data-testid="filter-graduation-year"
            type="number"
            min="1900"
            max={new Date().getFullYear() + 1}
            value={filters.graduation_year || ''}
            onChange={(e) => {
              const val = e.target.value;
              const year = val ? parseInt(val, 10) : '';
              if (val === '' || (year >= 1900 && year <= new Date().getFullYear() + 1)) {
                onFilterChange('graduation_year', val);
              }
            }}
            placeholder="e.g., 2015"
            aria-label="Filter by batch year"
            className={inputCls}
            style={inputStyle}
            onFocus={handleInputFocus}
            onBlur={handleInputBlur}
          />
        </div>

        {/* Location */}
        <div>
          <label className={labelCls} htmlFor="filter-location" style={{ color: 'var(--fc-text-muted)' }}>Location</label>
          <input
            id="filter-location"
            data-testid="filter-location"
            type="text"
            value={filters.location || ''}
            onChange={(e) => onFilterChange('location', e.target.value)}
            placeholder="e.g., Chennai"
            aria-label="Filter by location"
            className={inputCls}
            style={inputStyle}
            onFocus={handleInputFocus}
            onBlur={handleInputBlur}
          />
        </div>

        {/* Department */}
        <div>
          <label className={labelCls} htmlFor="filter-department" style={{ color: 'var(--fc-text-muted)' }}>Department</label>
          <input
            id="filter-department"
            data-testid="filter-department"
            type="text"
            value={filters.department || ''}
            onChange={(e) => onFilterChange('department', e.target.value)}
            placeholder="e.g., Marine Engineering"
            aria-label="Filter by department"
            className={inputCls}
            style={inputStyle}
            onFocus={handleInputFocus}
            onBlur={handleInputBlur}
          />
        </div>

        {/* Degree */}
        <div>
          <label className={labelCls} htmlFor="filter-degree-program" style={{ color: 'var(--fc-text-muted)' }}>Degree</label>
          <input
            id="filter-degree-program"
            data-testid="filter-degree-program"
            type="text"
            value={filters.degree_program || ''}
            onChange={(e) => onFilterChange('degree_program', e.target.value)}
            placeholder="e.g., B.E. Marine"
            aria-label="Filter by degree"
            className={inputCls}
            style={inputStyle}
            onFocus={handleInputFocus}
            onBlur={handleInputBlur}
          />
        </div>

        {/* Designation / Role */}
        <div>
          <label className={labelCls} htmlFor="filter-current-job-title" style={{ color: 'var(--fc-text-muted)' }}>Designation</label>
          <input
            id="filter-current-job-title"
            data-testid="filter-current-job-title"
            type="text"
            value={filters.current_job_title || ''}
            onChange={(e) => onFilterChange('current_job_title', e.target.value)}
            placeholder="e.g., Chief Engineer"
            aria-label="Filter by designation"
            className={inputCls}
            style={inputStyle}
            onFocus={handleInputFocus}
            onBlur={handleInputBlur}
          />
        </div>

        {/* Company */}
        <div>
          <label className={labelCls} htmlFor="filter-company" style={{ color: 'var(--fc-text-muted)' }}>Company</label>
          <input
            id="filter-company"
            data-testid="filter-company"
            type="text"
            value={filters.company || ''}
            onChange={(e) => onFilterChange('company', e.target.value)}
            placeholder="e.g., TCS"
            aria-label="Filter by company"
            className={inputCls}
            style={inputStyle}
            onFocus={handleInputFocus}
            onBlur={handleInputBlur}
          />
        </div>
      </div>

      {/* Footer with Apply + Clear buttons (useful for mobile drawer) */}
      <div className="border-t px-4 py-3" style={{ borderColor: 'var(--fc-divider)', background: 'var(--fc-surface-soft)' }}>
        <div className="flex items-center justify-between gap-3">
          <button
            type="button"
            onClick={onClearAll}
            disabled={!hasActiveFilters}
            className="inline-flex items-center justify-center min-h-[40px] px-4 rounded-lg text-sm font-medium transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
            style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-body)' }}
          >
            Clear
          </button>
          <span className="text-xs" style={{ color: 'var(--fc-text-muted)' }}>
            {hasActiveFilters ? 'Filters applied live' : 'No filters active'}
          </span>
        </div>
      </div>
    </div>
  );
}

DirectoryFilters.propTypes = {
  filters: PropTypes.shape({
    mentorsOnly: PropTypes.bool,
    graduation_year: PropTypes.oneOfType([PropTypes.string, PropTypes.number]),
    department: PropTypes.string,
    degree_program: PropTypes.string,
    current_job_title: PropTypes.string,
    company: PropTypes.string,
    location: PropTypes.string,
  }).isRequired,
  onFilterChange: PropTypes.func.isRequired,
  onClearAll: PropTypes.func.isRequired,
  mentorCount: PropTypes.number,
  className: PropTypes.string,
};

DirectoryFilters.defaultProps = {
  mentorCount: 0,
  className: '',
};

export default memo(DirectoryFilters);

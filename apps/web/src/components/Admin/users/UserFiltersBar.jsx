import React from 'react';
import PropTypes from 'prop-types';
import { XMarkIcon } from '@heroicons/react/24/outline';

const ROLE_OPTIONS = [
  { value: 'all', label: 'All Roles' },
  { value: 'alumni', label: 'Alumni' },
  { value: 'student', label: 'Student' },
  { value: 'employer', label: 'Employer' },
  { value: 'admin', label: 'Admin & Super Admin' },
  { value: 'placement', label: 'Placement Officer' },
];

const STATUS_OPTIONS = [
  { value: 'all', label: 'All Status' },
  { value: 'pending', label: 'Pending' },
  { value: 'approved', label: 'Approved' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'deleted', label: 'Deleted' },
];

const MENTOR_STATUS_OPTIONS = [
  { value: 'all', label: 'Mentor: Any' },
  { value: 'approved', label: 'Mentor: Approved' },
  { value: 'pending', label: 'Mentor: Pending' },
  { value: 'rejected', label: 'Mentor: Rejected' },
  { value: 'not_set', label: 'Mentor: Not Set' },
];

export default function UserFiltersBar({
  search,
  onSearchChange,
  filters,
  onFiltersChange,
}) {
  const handleRoleChange = (e) => {
    onFiltersChange({ ...filters, role: e.target.value });
  };

  const handleStatusChange = (e) => {
    onFiltersChange({ ...filters, status: e.target.value });
  };

  const handleMentorStatusChange = (e) => {
    onFiltersChange({ ...filters, mentorStatus: e.target.value });
  };

  return (
    <div className="au-filters-bar">
      {/* Search */}
      <div className="au-search-input">
        <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
        </svg>
        <input
          id="admin-users-search"
          type="text"
          placeholder="Search by name, email, or role…"
          value={search}
          onChange={(e) => onSearchChange(e.target.value)}
        />
        {search && (
          <button
            type="button"
            onClick={() => onSearchChange('')}
            aria-label="Clear search"
            className="au-search-clear"
          >
            <XMarkIcon className="w-[18px] h-[18px]" />
          </button>
        )}
      </div>

      {/* Role filter */}
      <select
        id="admin-users-role"
        className="au-filter-select"
        value={filters.role}
        onChange={handleRoleChange}
        aria-label="Filter by role"
      >
        {ROLE_OPTIONS.map((opt) => (
          <option key={opt.value} value={opt.value}>
            {opt.label}
          </option>
        ))}
      </select>

      {/* Status filter */}
      <select
        id="admin-users-status"
        className="au-filter-select"
        value={filters.status}
        onChange={handleStatusChange}
        aria-label="Filter by status"
      >
        {STATUS_OPTIONS.map((opt) => (
          <option key={opt.value} value={opt.value}>
            {opt.label}
          </option>
        ))}
      </select>

      {/* Mentor status filter */}
      <select
        id="admin-users-mentor-status"
        className="au-filter-select"
        value={filters.mentorStatus || 'all'}
        onChange={handleMentorStatusChange}
        aria-label="Filter by mentor status"
      >
        {MENTOR_STATUS_OPTIONS.map((opt) => (
          <option key={opt.value} value={opt.value}>
            {opt.label}
          </option>
        ))}
      </select>
    </div>
  );
}

UserFiltersBar.propTypes = {
  search: PropTypes.string,
  onSearchChange: PropTypes.func,
  filters: PropTypes.object,
  onFiltersChange: PropTypes.func,
};

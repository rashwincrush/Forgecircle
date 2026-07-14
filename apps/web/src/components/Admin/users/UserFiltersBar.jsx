import React from 'react';
import PropTypes from 'prop-types';
import { MagnifyingGlassIcon, XMarkIcon } from '@heroicons/react/24/outline';

const ROLE_OPTIONS = [
  { value: 'all', label: 'All Roles' },
  { value: 'alumni', label: 'Alumni' },
  { value: 'employer', label: 'Employer' },
  { value: 'admin', label: 'Admin & Super Admin' },
];

const STATUS_OPTIONS = [
  { value: 'all', label: 'All Statuses' },
  { value: 'approved', label: 'Approved' },
  { value: 'pending', label: 'Pending' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'deleted', label: 'Deleted' },
];

const MENTOR_STATUS_OPTIONS = [
  { value: 'all', label: 'All' },
  { value: 'not_set', label: 'Not set' },
  { value: 'pending', label: 'Pending' },
  { value: 'approved', label: 'Approved' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'suspended', label: 'Suspended' },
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
    <div className="flex items-center gap-3 flex-wrap w-full">
      {/* Search — prototype: icon + input with 12px radius */}
      <div className="flex-1 min-w-[240px] relative">
        <div className="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
          <MagnifyingGlassIcon className="w-[18px] h-[18px] text-slate-400" aria-hidden="true" />
        </div>
        <input
          id="admin-users-search"
          type="text"
          className="block w-full rounded-xl border border-slate-200 bg-slate-50 pl-10 pr-10 py-2.5 text-sm text-slate-900 placeholder:text-slate-400 focus:border-slate-900 focus:ring-[3px] focus:ring-slate-900/10 focus:outline-none transition"
          placeholder="Search by name, email, or role…"
          value={search}
          onChange={(e) => onSearchChange(e.target.value)}
        />
        {search && (
          <button
            type="button"
            onClick={() => onSearchChange('')}
            aria-label="Clear search"
            className="absolute inset-y-0 right-0 pr-3 flex items-center text-slate-400 hover:text-slate-600"
          >
            <XMarkIcon className="w-5 h-5" />
          </button>
        )}
      </div>

      {/* Role filter */}
      <select
        id="admin-users-role"
        className="rounded-xl border border-slate-200 bg-slate-50 px-3.5 py-2.5 text-[13px] font-medium text-slate-900 focus:border-slate-900 focus:ring-[3px] focus:ring-slate-900/10 focus:outline-none transition cursor-pointer"
        value={filters.role}
        onChange={handleRoleChange}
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
        className="rounded-xl border border-slate-200 bg-slate-50 px-3.5 py-2.5 text-[13px] font-medium text-slate-900 focus:border-slate-900 focus:ring-[3px] focus:ring-slate-900/10 focus:outline-none transition cursor-pointer"
        value={filters.status}
        onChange={handleStatusChange}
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
        className="rounded-xl border border-slate-200 bg-slate-50 px-3.5 py-2.5 text-[13px] font-medium text-slate-900 focus:border-slate-900 focus:ring-[3px] focus:ring-slate-900/10 focus:outline-none transition cursor-pointer"
        value={filters.mentorStatus || 'all'}
        onChange={handleMentorStatusChange}
      >
        {MENTOR_STATUS_OPTIONS.map((opt) => (
          <option key={opt.value} value={opt.value}>
            Mentor: {opt.label}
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

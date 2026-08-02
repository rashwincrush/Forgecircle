/**
 * EligibilityRuleForm — Create/edit deterministic placement eligibility rule
 * ForgeRouter V4 Phase 2 / Design System Refresh
 */

import React, { useState, useEffect, useRef } from 'react';
import { validateEligibilityRule, formatStringArray } from '../../utils/placementValidation';
import { Button } from '../ui/button';
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardFooter,
} from '../ui/card';
import { FormInput, FormSelect, FormCheckbox } from '../Admin/placement/shared';
import { ChevronDownIcon, CheckIcon, XMarkIcon } from '@heroicons/react/24/outline';

const DEPARTMENT_OPTIONS = [
  'Computer Science',
  'Information Technology',
  'Electronics & Communication',
  'Electrical & Electronics',
  'Mechanical Engineering',
  'Civil Engineering',
  'Chemical Engineering',
  'Biotechnology',
  'Aerospace Engineering',
  'Industrial Engineering',
  'Metallurgical Engineering',
  'Automobile Engineering',
];

const INITIAL = {
  rule_name: '',
  job_id: '',
  min_cgpa: '',
  max_backlogs: '',
  eligible_departments: [],
  eligible_batches: '',
  manual_override_allowed: false,
  is_active: true,
};

/**
 * DepartmentMultiSelect — custom multi-select with checkboxes, chips,
 * Select All / Clear controls. Stores value as an array of strings.
 */
function DepartmentMultiSelect({ value, onChange, error }) {
  const [open, setOpen] = useState(false);
  const containerRef = useRef(null);
  const selected = Array.isArray(value) ? value : [];

  const toggle = (dept) => {
    if (selected.includes(dept)) {
      onChange(selected.filter((d) => d !== dept));
    } else {
      onChange([...selected, dept]);
    }
  };

  const selectAll = () => onChange([...DEPARTMENT_OPTIONS]);
  const clearAll = () => onChange([]);

  const removeChip = (dept, e) => {
    e.stopPropagation();
    onChange(selected.filter((d) => d !== dept));
  };

  // Close dropdown when clicking outside
  useEffect(() => {
    const handleClickOutside = (e) => {
      if (containerRef.current && !containerRef.current.contains(e.target)) {
        setOpen(false);
      }
    };
    if (open) {
      document.addEventListener('mousedown', handleClickOutside);
    }
    return () => document.removeEventListener('mousedown', handleClickOutside);
  }, [open]);

  return (
    <div className="space-y-1.5" ref={containerRef}>
      <label className="block text-sm font-medium text-gray-700">Eligible Departments</label>

      {/* Selected chips */}
      {selected.length > 0 && (
        <div className="flex flex-wrap gap-1.5">
          {selected.map((dept) => (
            <span
              key={dept}
              className="inline-flex items-center gap-1 rounded-full bg-ocean-50 px-2.5 py-1 text-xs font-medium text-ocean-700"
            >
              {dept}
              <button
                type="button"
                onClick={(e) => removeChip(dept, e)}
                className="ml-0.5 rounded-full hover:bg-ocean-100 p-0.5"
                aria-label={`Remove ${dept}`}
                data-testid={`dept-chip-remove-${dept}`}
              >
                <XMarkIcon className="w-3 h-3" />
              </button>
            </span>
          ))}
        </div>
      )}

      {/* Dropdown trigger */}
      <div className="relative">
        <button
          type="button"
          onClick={() => setOpen((o) => !o)}
          className={`w-full rounded-lg border-2 bg-white px-3 py-2 text-sm text-left transition-all focus:outline-none focus:ring-2 focus:ring-ocean-500 focus:ring-offset-1 min-h-[44px] flex items-center justify-between ${
            open ? 'border-ocean-500' : 'border-ocean-200'
          } ${error ? 'border-red-300 focus:border-red-500 focus:ring-red-500' : ''}`}
          data-testid="eligibility-rule-departments-trigger"
        >
          <span className={selected.length === 0 ? 'text-gray-400' : 'text-gray-900'}>
            {selected.length === 0
              ? 'Select departments…'
              : `${selected.length} department${selected.length === 1 ? '' : 's'} selected`}
          </span>
          <ChevronDownIcon className={`w-4 h-4 text-gray-400 transition-transform ${open ? 'rotate-180' : ''}`} />
        </button>

        {open && (
          <div
            className="absolute z-20 mt-1 w-full rounded-lg border-2 border-ocean-200 bg-white shadow-lg max-h-64 overflow-y-auto"
            data-testid="eligibility-rule-departments-dropdown"
          >
            {/* Select All / Clear controls */}
            <div className="sticky top-0 flex items-center justify-between gap-2 bg-gray-50 px-3 py-2 border-b border-gray-100">
              <button
                type="button"
                onClick={selectAll}
                className="text-xs font-medium text-ocean-600 hover:text-ocean-700 hover:underline"
                data-testid="dept-select-all"
              >
                Select All
              </button>
              <button
                type="button"
                onClick={clearAll}
                className="text-xs font-medium text-gray-500 hover:text-gray-700 hover:underline"
                data-testid="dept-clear-all"
              >
                Clear
              </button>
            </div>

            {/* Options list */}
            <ul className="py-1">
              {DEPARTMENT_OPTIONS.map((dept) => {
                const isSelected = selected.includes(dept);
                return (
                  <li key={dept}>
                    <label
                      className={`flex items-center gap-2.5 px-3 py-2 text-sm cursor-pointer hover:bg-ocean-50 ${
                        isSelected ? 'bg-ocean-50/50' : ''
                      }`}
                    >
                      <input
                        type="checkbox"
                        checked={isSelected}
                        onChange={() => toggle(dept)}
                        className="h-4 w-4 rounded border-2 border-ocean-300 text-ocean-600 focus:ring-ocean-500"
                        data-testid={`dept-option-${dept}`}
                      />
                      <span className="text-gray-900">{dept}</span>
                      {isSelected && <CheckIcon className="w-4 h-4 text-ocean-600 ml-auto" />}
                    </label>
                  </li>
                );
              })}
            </ul>
          </div>
        )}
      </div>

      <p className="text-xs text-gray-500">Select the departments eligible for this rule.</p>
      {error && <p className="text-xs text-red-600">{error}</p>}
    </div>
  );
}

export default function EligibilityRuleForm({ driveId, jobs, existing, onSave, onCancel, loading }) {
  const [form, setForm] = useState(INITIAL);
  const [errors, setErrors] = useState({});
  const isEditing = Boolean(existing?.id);

  useEffect(() => {
    if (existing) {
      setForm({
        rule_name: existing.rule_name || '',
        job_id: existing.job_id || '',
        min_cgpa: existing.min_cgpa ?? '',
        max_backlogs: existing.max_backlogs ?? '',
        eligible_departments: Array.isArray(existing.eligible_departments)
          ? existing.eligible_departments
          : formatStringArray(existing.eligible_departments),
        eligible_batches: Array.isArray(existing.eligible_batches)
          ? existing.eligible_batches.join(', ')
          : existing.eligible_batches || '',
        manual_override_allowed: existing.manual_override_allowed || false,
        is_active: existing.is_active !== false,
      });
    } else {
      setForm(INITIAL);
    }
    setErrors({});
  }, [existing]);

  const handleChange = (e) => {
    const { name, value, type, checked } = e.target;
    setForm((prev) => ({
      ...prev,
      [name]: type === 'checkbox' ? checked : value,
    }));
    if (errors[name]) {
      setErrors((prev) => ({ ...prev, [name]: undefined }));
    }
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    const payload = {
      ...form,
      placement_drive_id: driveId,
      min_cgpa: form.min_cgpa === '' ? null : Number(form.min_cgpa),
      max_backlogs: form.max_backlogs === '' ? null : Number(form.max_backlogs),
      eligible_departments: formatStringArray(form.eligible_departments),
      eligible_batches: formatStringArray(form.eligible_batches),
    };

    if (payload.job_id === '') {
      payload.job_id = null;
    }

    const { isValid, errors: validationErrors } = validateEligibilityRule(payload);
    if (!isValid) {
      setErrors(validationErrors);
      return;
    }

    onSave(payload);
  };

  const jobOptions = [
    { value: '', label: 'All jobs in this drive' },
    ...(jobs || []).map((job) => ({ value: job.id, label: job.title })),
  ];

  return (
    <Card>
      <form onSubmit={handleSubmit}>
        <CardHeader>
          <CardTitle>{isEditing ? 'Edit Eligibility Rule' : 'New Eligibility Rule'}</CardTitle>
        </CardHeader>
        <CardContent className="space-y-6">
          <FormInput
            label="Rule Name"
            name="rule_name"
            placeholder="e.g., CSE 2026 batch with 7.5 CGPA"
            value={form.rule_name}
            onChange={handleChange}
            data-testid="eligibility-rule-name"
            error={errors.rule_name}
            className="md:col-span-2"
          />

          <FormSelect
            label="Applies to Job"
            name="job_id"
            options={jobOptions}
            value={form.job_id}
            onChange={handleChange}
            data-testid="eligibility-rule-job"
            hint="Leave as “All jobs” to apply this rule across the entire drive."
          />

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-6">
            <FormInput
              label="Minimum CGPA"
              name="min_cgpa"
              type="number"
              step="0.01"
              min="0"
              max="10"
              placeholder="e.g., 7.5"
              value={form.min_cgpa}
              onChange={handleChange}
              data-testid="eligibility-rule-cgpa"
              error={errors.min_cgpa}
              hint="Leave blank to allow any CGPA."
            />

            <FormInput
              label="Maximum Backlogs"
              name="max_backlogs"
              type="number"
              min="0"
              placeholder="e.g., 0"
              value={form.max_backlogs}
              onChange={handleChange}
              data-testid="eligibility-rule-backlogs"
              error={errors.max_backlogs}
              hint="Leave blank to allow any number of backlogs."
            />
          </div>

          <div data-testid="eligibility-rule-departments">
            <DepartmentMultiSelect
              value={form.eligible_departments}
              onChange={(depts) => {
                setForm((prev) => ({ ...prev, eligible_departments: depts }));
                if (errors.eligible_departments) {
                  setErrors((prev) => ({ ...prev, eligible_departments: undefined }));
                }
              }}
              error={errors.eligible_departments}
            />
          </div>

          <FormInput
            label="Eligible Batches"
            name="eligible_batches"
            placeholder="e.g., 2026, 2027"
            value={form.eligible_batches}
            onChange={handleChange}
            data-testid="eligibility-rule-batches"
            error={errors.eligible_batches}
            hint="Comma-separated graduating years."
          />

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-2">
            <FormCheckbox
              name="manual_override_allowed"
              label="Allow manual override"
              hint="Admins can mark an ineligible student as eligible."
              checked={form.manual_override_allowed}
              onChange={handleChange}
              data-testid="eligibility-rule-override"
            />
            <FormCheckbox
              name="is_active"
              label="Active"
              hint="Inactive rules are ignored when evaluating eligibility."
              checked={form.is_active}
              onChange={handleChange}
              data-testid="eligibility-rule-active"
            />
          </div>
        </CardContent>
        <CardFooter className="flex justify-end gap-3 border-t border-gray-100 pt-6">
          <Button type="button" onClick={onCancel} variant="outline" disabled={loading}>
            Cancel
          </Button>
          <Button type="submit" disabled={loading} data-testid="eligibility-rule-save">
            {loading ? 'Saving...' : 'Save Rule'}
          </Button>
        </CardFooter>
      </form>
    </Card>
  );
}

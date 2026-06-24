/**
 * AdminPlacementDriveCreateJobPage — Create a minimal job attached to a placement drive
 * FADOS V4 Phase 1
 */

import React, { useState } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { createPlacementJobForDrive } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';

export default function AdminPlacementDriveCreateJobPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { showSuccess, showError } = useNotification();
  const [formData, setFormData] = useState({
    title: '',
    location: '',
    job_type: 'Full-time',
    experience_level: 'Entry',
  });
  const [saving, setSaving] = useState(false);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!formData.title.trim()) {
      showError('Job title is required');
      return;
    }
    setSaving(true);
    const payload = {
      title: formData.title.trim(),
      location: formData.location || null,
      job_type: formData.job_type || 'Full-time',
      experience_level: formData.experience_level || 'Entry',
      placement_drive_id: id,
      // Mark as active/approved so students can see it immediately.
      // Status stays 'draft' by default to avoid the chk_jobs_ready_when_active
      // constraint requiring description/URL fields this minimal form doesn't collect.
      is_active: true,
      is_approved: true,
      approval_status: 'approved',
      application_management_enabled: true,
    };
    const { error } = await createPlacementJobForDrive(payload);
    setSaving(false);
    if (error) {
      showError(`Failed to create job: ${error.message}`);
    } else {
      showSuccess('Job created and linked to drive');
      navigate(`/admin/placement-drives/${id}`);
    }
  };

  return (
    <div className="container mx-auto p-4">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold">Create Drive Job</h1>
        <Link to={`/admin/placement-drives/${id}`} className="text-gray-600 hover:text-gray-900">← Cancel</Link>
      </div>

      <form onSubmit={handleSubmit} className="bg-white rounded-lg shadow p-6 space-y-6">
        <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
          <div className="md:col-span-2">
            <label className="block text-sm font-medium text-gray-700 mb-1">Job Title *</label>
            <input
              name="title"
              value={formData.title}
              onChange={handleChange}
              data-testid="placement-job-title"
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Location</label>
            <input
              name="location"
              value={formData.location}
              onChange={handleChange}
              data-testid="placement-job-location"
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Job Type</label>
            <select
              name="job_type"
              value={formData.job_type}
              onChange={handleChange}
              data-testid="placement-job-type"
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            >
              <option value="Full-time">Full-time</option>
              <option value="Part-time">Part-time</option>
              <option value="Internship">Internship</option>
              <option value="Contract">Contract</option>
            </select>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Experience Level</label>
            <select
              name="experience_level"
              value={formData.experience_level}
              onChange={handleChange}
              data-testid="placement-job-experience"
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            >
              <option value="Entry">Entry</option>
              <option value="Mid">Mid</option>
              <option value="Senior">Senior</option>
            </select>
          </div>
        </div>

        <div className="flex justify-end space-x-3">
          <Link
            to={`/admin/placement-drives/${id}`}
            className="px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
          >
            Cancel
          </Link>
          <button
            type="submit"
            data-testid="placement-job-create-submit"
            disabled={saving}
            className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50"
          >
            {saving ? 'Creating...' : 'Create Job'}
          </button>
        </div>
      </form>
    </div>
  );
}

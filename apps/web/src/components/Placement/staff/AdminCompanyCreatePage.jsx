/**
 * AdminCompanyCreatePage — Create a new company in the CRM
 * ForgeRouter V4 Phase 1
 */

import React, { useState } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { useAuth } from '../../../contexts/AuthContext';
import { createCompanyCrm } from '../../../api/placementApi';
import { validateCompanyCrm, VERIFICATION_STATUS, RELATIONSHIP_STATUS } from '../../../utils/placementValidation';
import { useNotification } from '../../../hooks/useNotification';
import { usePermissions } from '../../../hooks/usePermissions';

export default function AdminCompanyCreatePage() {
  const navigate = useNavigate();
  const { user, profile } = useAuth();
  const { showSuccess, showError } = useNotification();
  const [formData, setFormData] = useState({
    name: '',
    industry: '',
    website: '',
    linkedin_url: '',
    location: '',
    verification_status: 'pending',
    relationship_status: 'prospect',
    notes: '',
  });
  const [errors, setErrors] = useState({});
  const [saving, setSaving] = useState(false);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
    if (errors[name]) {
      setErrors((prev) => ({ ...prev, [name]: undefined }));
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const validation = validateCompanyCrm(formData);
    if (!validation.isValid) {
      setErrors(validation.errors);
      return;
    }
    setSaving(true);
    const payload = {
      name: formData.name,
      tenant_id: profile?.tenant_id,
      created_by: user?.id,
      industry: formData.industry || null,
      website: formData.website || null,
      linkedin_url: formData.linkedin_url || null,
      location: formData.location || null,
      verification_status: formData.verification_status,
      relationship_status: formData.relationship_status,
      notes: formData.notes || null,
    };
    const { data, error } = await createCompanyCrm(payload);
    setSaving(false);
    if (error) {
      showError(`Failed to create company: ${error.message}`);
    } else {
      showSuccess('Company created successfully');
      navigate(`/placement-staff/companies/${data.id}`);
    }
  };

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  return (
    <div className="container mx-auto p-4">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold">Create Company</h1>
        <Link to="/placement-staff/companies" className="text-gray-600 hover:text-gray-900">← Cancel</Link>
      </div>

      <form onSubmit={handleSubmit} className="bg-white rounded-lg shadow p-6 space-y-6">
        <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
          <div className="md:col-span-2">
            <label className="block text-sm font-medium text-gray-700 mb-1">Company Name *</label>
            <input
              name="name"
              value={formData.name}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            />
            {errors.name && <p className="text-red-600 text-sm mt-1">{errors.name}</p>}
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Industry</label>
            <input
              name="industry"
              value={formData.industry || ''}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            />
            {errors.industry && <p className="text-red-600 text-sm mt-1">{errors.industry}</p>}
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Location</label>
            <input
              name="location"
              value={formData.location || ''}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            />
            {errors.location && <p className="text-red-600 text-sm mt-1">{errors.location}</p>}
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Website</label>
            <input
              name="website"
              value={formData.website || ''}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
              placeholder="https://example.com"
            />
            {errors.website && <p className="text-red-600 text-sm mt-1">{errors.website}</p>}
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">LinkedIn URL</label>
            <input
              name="linkedin_url"
              value={formData.linkedin_url || ''}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
              placeholder="https://linkedin.com/company/..."
            />
            {errors.linkedin_url && <p className="text-red-600 text-sm mt-1">{errors.linkedin_url}</p>}
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Verification Status</label>
            <select
              name="verification_status"
              value={formData.verification_status || 'pending'}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            >
              {VERIFICATION_STATUS.map((s) => (
                <option key={s} value={s} className="capitalize">{s}</option>
              ))}
            </select>
            {errors.verification_status && <p className="text-red-600 text-sm mt-1">{errors.verification_status}</p>}
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Relationship Status</label>
            <select
              name="relationship_status"
              value={formData.relationship_status || 'prospect'}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            >
              {RELATIONSHIP_STATUS.map((s) => (
                <option key={s} value={s} className="capitalize">{s}</option>
              ))}
            </select>
            {errors.relationship_status && <p className="text-red-600 text-sm mt-1">{errors.relationship_status}</p>}
          </div>

          <div className="md:col-span-2">
            <label className="block text-sm font-medium text-gray-700 mb-1">Notes</label>
            <textarea
              name="notes"
              value={formData.notes || ''}
              onChange={handleChange}
              rows={3}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            />
            {errors.notes && <p className="text-red-600 text-sm mt-1">{errors.notes}</p>}
          </div>
        </div>

        <div className="flex justify-end space-x-3">
          <Link
            to="/placement-staff/companies"
            className="px-4 py-2 min-h-[44px] border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
          >
            Cancel
          </Link>
          <button
            type="submit"
            data-testid="company-create-submit"
            disabled={saving}
            className="px-4 py-2 min-h-[44px] border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700 disabled:opacity-50"
          >
            {saving ? 'Creating...' : 'Create Company'}
          </button>
        </div>
      </form>
    </div>
  );
}

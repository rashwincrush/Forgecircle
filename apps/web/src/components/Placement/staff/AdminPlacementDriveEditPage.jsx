/**
 * AdminPlacementDriveEditPage — Edit draft placement drive
 * ForgeRouter V4 Phase 1
 */

import React, { useEffect, useState } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import {
  fetchPlacementDrive,
  updatePlacementDrive,
  fetchVerifiedCompanies,
} from '../../../api/placementApi';
import {
  validatePlacementDrive,
  DRIVE_SEASONS,
  DRIVE_TYPES,
  DRIVE_STATUSES,
} from '../../../utils/placementValidation';
import { useNotification } from '../../../hooks/useNotification';
import { usePermissions } from '../../../hooks/usePermissions';

function toDatetimeLocal(value) {
  if (!value) return '';
  const d = new Date(value);
  if (Number.isNaN(d.getTime())) return '';
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export default function AdminPlacementDriveEditPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { showSuccess, showError } = useNotification();
  const [formData, setFormData] = useState({
    title: '',
    description: '',
    company_id: '',
    academic_year: '',
    season: 'autumn',
    drive_type: 'campus',
    status: 'draft',
    open_at: '',
    close_at: '',
  });
  const [errors, setErrors] = useState({});
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [companies, setCompanies] = useState([]);

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      const [driveRes, companiesRes] = await Promise.all([
        fetchPlacementDrive(id),
        fetchVerifiedCompanies(),
      ]);

      if (driveRes.error) {
        showError('Failed to load drive');
      } else {
        const d = driveRes.data;
        setFormData({
          title: d.title || '',
          description: d.description || '',
          company_id: d.company_id || '',
          academic_year: d.academic_year || '',
          season: d.season || 'autumn',
          drive_type: d.drive_type || 'campus',
          status: d.status || 'draft',
          open_at: toDatetimeLocal(d.open_at),
          close_at: toDatetimeLocal(d.close_at),
        });
      }

      if (companiesRes.error) {
        showError('Failed to load companies');
      } else {
        setCompanies(companiesRes.data || []);
      }
      setLoading(false);
    };
    load();
  }, [id, showError]);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
    if (errors[name]) {
      setErrors((prev) => ({ ...prev, [name]: undefined }));
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const validation = validatePlacementDrive(formData);
    if (!validation.isValid) {
      setErrors(validation.errors);
      return;
    }
    setSaving(true);
    const payload = {
      title: formData.title,
      description: formData.description || null,
      company_id: formData.company_id || null,
      academic_year: formData.academic_year,
      season: formData.season,
      drive_type: formData.drive_type,
      status: formData.status,
      open_at: formData.open_at || null,
      close_at: formData.close_at || null,
    };
    const { error } = await updatePlacementDrive(id, payload);
    setSaving(false);
    if (error) {
      showError(`Failed to save drive: ${error.message}`);
    } else {
      showSuccess('Placement drive updated');
      navigate(`/placement-staff/drives/${id}`);
    }
  };

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
      </div>
    );
  }

  return (
    <div className="container mx-auto p-4">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold">Edit Placement Drive</h1>
        <Link to={`/placement-staff/drives/${id}`} className="text-gray-600 hover:text-gray-900">← Cancel</Link>
      </div>

      <form onSubmit={handleSubmit} className="bg-white rounded-lg shadow p-6 space-y-6">
        <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
          <div className="md:col-span-2">
            <label className="block text-sm font-medium text-gray-700 mb-1">Title *</label>
            <input
              name="title"
              value={formData.title}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            />
            {errors.title && <p className="text-red-600 text-sm mt-1">{errors.title}</p>}
          </div>

          <div className="md:col-span-2">
            <label className="block text-sm font-medium text-gray-700 mb-1">Description</label>
            <textarea
              name="description"
              value={formData.description}
              onChange={handleChange}
              rows={3}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            />
            {errors.description && <p className="text-red-600 text-sm mt-1">{errors.description}</p>}
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Company</label>
            <select
              name="company_id"
              value={formData.company_id}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            >
              <option value="">Select verified company</option>
              {companies.map((company) => (
                <option key={company.id} value={company.id}>{company.name}</option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Academic Year *</label>
            <input
              name="academic_year"
              value={formData.academic_year}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
              placeholder="e.g. 2026-27"
            />
            {errors.academic_year && <p className="text-red-600 text-sm mt-1">{errors.academic_year}</p>}
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Season *</label>
            <select
              name="season"
              value={formData.season}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            >
              {DRIVE_SEASONS.map((s) => (
                <option key={s} value={s} className="capitalize">{s}</option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Drive Type *</label>
            <select
              name="drive_type"
              value={formData.drive_type}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            >
              {DRIVE_TYPES.map((t) => (
                <option key={t} value={t} className="capitalize">{t}</option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Status *</label>
            <select
              name="status"
              value={formData.status}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            >
              {DRIVE_STATUSES.map((s) => (
                <option key={s} value={s} className="capitalize">{s}</option>
              ))}
            </select>
            {errors.status && <p className="text-red-600 text-sm mt-1">{errors.status}</p>}
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Open At</label>
            <input
              type="datetime-local"
              name="open_at"
              value={formData.open_at}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Close At</label>
            <input
              type="datetime-local"
              name="close_at"
              value={formData.close_at}
              onChange={handleChange}
              className="w-full min-h-[44px] rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm"
            />
            {errors.close_at && <p className="text-red-600 text-sm mt-1">{errors.close_at}</p>}
          </div>
        </div>

        <div className="flex justify-end space-x-3">
          <Link
            to={`/placement-staff/drives/${id}`}
            className="px-4 py-2 min-h-[44px] border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
          >
            Cancel
          </Link>
          <button
            type="submit"
            disabled={saving}
            className="px-4 py-2 min-h-[44px] border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700 disabled:opacity-50"
          >
            {saving ? 'Saving...' : 'Save Drive'}
          </button>
        </div>
      </form>
    </div>
  );
}

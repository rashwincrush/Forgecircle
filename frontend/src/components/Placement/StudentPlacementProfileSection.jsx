/**
 * StudentPlacementProfileSection
 * FADOS V4 Phase 1
 * Visible to students, alumni, and admins (own profile for admin as a user; admin full management is separate).
 */

import React, { useEffect, useState, useRef } from 'react';
import {
  fetchStudentPlacementProfile,
  upsertStudentPlacementProfile,
  updatePlacementProfileComplete,
} from '../../api/placementApi';
import {
  validateStudentPlacementProfile,
  BACKLOG_STATUS,
  isPlacementProfileComplete,
  formatCertificationsForDb,
} from '../../utils/placementValidation';
import { useAuth } from '../../contexts/AuthContext';
import { useNotification } from '../../hooks/useNotification';

export default function StudentPlacementProfileSection() {
  const { profile } = useAuth();
  const { addNotification } = useNotification();
  const [formData, setFormData] = useState({
    cgpa: '',
    backlog_status: 'none',
    certifications: [],
  });
  const [errors, setErrors] = useState({});
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [isEditing, setIsEditing] = useState(false);
  const lastProfileIdRef = useRef(null);

  useEffect(() => {
    const load = async () => {
      if (!profile?.id) {
        setLoading(false);
        return;
      }
      if (lastProfileIdRef.current === profile.id) return;
      lastProfileIdRef.current = profile.id;
      setLoading(true);
      const { data, error } = await fetchStudentPlacementProfile(profile.id);
      if (error && error.code !== 'PGRST116') {
        addNotification('Failed to load placement profile', 'error');
      } else if (data) {
        setFormData({
          cgpa: data.cgpa ?? '',
          backlog_status: data.backlog_status || 'none',
          certifications: data.certifications || [],
        });
      }
      setLoading(false);
    };
    load();
  }, [profile?.id, addNotification]);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
    if (errors[name]) {
      setErrors((prev) => ({ ...prev, [name]: undefined }));
    }
  };

  const handleCertificationsChange = (e) => {
    const raw = e.target.value;
    const certs = raw
      .split('\n')
      .map((s) => s.trim())
      .filter(Boolean)
      .slice(0, 50);
    setFormData((prev) => ({ ...prev, certifications: certs }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const validation = validateStudentPlacementProfile(formData);
    if (!validation.isValid) {
      setErrors(validation.errors);
      return;
    }

    setSaving(true);
    const payload = {
      profile_id: profile.id,
      cgpa: formData.cgpa === '' ? null : Number(formData.cgpa),
      backlog_status: formData.backlog_status,
      certifications: formatCertificationsForDb(formData.certifications),
    };

    const { error: upsertError } = await upsertStudentPlacementProfile(payload);
    const complete = isPlacementProfileComplete({
      cgpa: payload.cgpa,
      backlog_status: payload.backlog_status,
    });
    const { error: profileUpdateError } = await updatePlacementProfileComplete(profile.id, complete);

    setSaving(false);
    if (upsertError || profileUpdateError) {
      addNotification(
        `Failed to save placement profile: ${upsertError?.message || profileUpdateError?.message}`,
        'error'
      );
    } else {
      addNotification('Placement profile saved', 'success');
      setIsEditing(false);
    }
  };

  const certificationValue = Array.isArray(formData.certifications)
    ? formData.certifications.join('\n')
    : '';

  const isComplete = isPlacementProfileComplete({
    cgpa: formData.cgpa,
    backlog_status: formData.backlog_status,
  });

  return (
    <div className="glass-card rounded-lg p-6">
      <div className="flex justify-between items-start mb-4">
        <div>
          <h2 className="text-xl font-semibold text-gray-900">Placement Profile</h2>
          <p className="text-sm text-gray-500">
            {isComplete ? 'Profile complete' : 'Profile incomplete'}
          </p>
        </div>
        {!isEditing && (
          <button
            onClick={() => setIsEditing(true)}
            data-testid="placement-profile-edit"
            className="text-sm text-indigo-600 hover:text-indigo-900 font-medium"
          >
            Edit
          </button>
        )}
      </div>

      {loading ? (
        <div className="flex justify-center py-4">
          <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-indigo-500"></div>
        </div>
      ) : isEditing ? (
        <form onSubmit={handleSubmit} className="space-y-4">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">CGPA (0.00–10.00)</label>
              <input
                name="cgpa"
                type="number"
                step="0.01"
                min="0"
                max="10"
                value={formData.cgpa}
                onChange={handleChange}
                className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              />
              {errors.cgpa && <p className="text-red-600 text-sm mt-1">{errors.cgpa}</p>}
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Backlog Status *</label>
              <select
                name="backlog_status"
                value={formData.backlog_status}
                onChange={handleChange}
                className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              >
                {BACKLOG_STATUS.map((s) => (
                  <option key={s} value={s} className="capitalize">{s}</option>
                ))}
              </select>
              {errors.backlog_status && <p className="text-red-600 text-sm mt-1">{errors.backlog_status}</p>}
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Certifications (one per line, max 50)
            </label>
            <textarea
              data-testid="placement-certifications-input"
              value={certificationValue}
              onChange={handleCertificationsChange}
              rows={4}
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
            />
            {errors.certifications && <p className="text-red-600 text-sm mt-1">{errors.certifications}</p>}
          </div>

          <div className="flex justify-end space-x-3">
            <button
              type="button"
              onClick={() => setIsEditing(false)}
              className="px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
            >
              Cancel
            </button>
            <button
              type="submit"
              data-testid="placement-profile-save"
              disabled={saving}
              className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50"
            >
              {saving ? 'Saving...' : 'Save'}
            </button>
          </div>
        </form>
      ) : (
        <div className="space-y-3">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <span className="text-sm text-gray-500">CGPA</span>
              <p className="text-sm font-medium text-gray-900">{formData.cgpa || '—'}</p>
            </div>
            <div>
              <span className="text-sm text-gray-500">Backlog Status</span>
              <p className="text-sm font-medium text-gray-900 capitalize">{formData.backlog_status}</p>
            </div>
          </div>
          <div>
            <span className="text-sm text-gray-500">Certifications</span>
            {formData.certifications.length === 0 ? (
              <p className="text-sm text-gray-900">—</p>
            ) : (
              <ul className="list-disc list-inside text-sm text-gray-900">
                {formData.certifications.map((cert, index) => (
                  <li key={index}>{cert}</li>
                ))}
              </ul>
            )}
          </div>
        </div>
      )}
    </div>
  );
}

/**
 * StudentPlacementProfileSection
 * ForgeRouter V4 Phase 1
 * Visible to students, alumni, and admins (own profile for admin as a user; admin full management is separate).
 */

import React, { useEffect, useState, useRef } from 'react';
import {
  fetchStudentPlacementProfile,
  upsertStudentPlacementProfile,
  updatePlacementProfileComplete,
  fetchMyPlacementApplications,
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
  const { showSuccess, showError } = useNotification();
  const [formData, setFormData] = useState({
    cgpa: '',
    backlog_status: 'none',
    certifications: [],
    // PLM-05: Expanded placement profile fields
    skills: [],
    projects: '',
    internship_experience: '',
    linkedin_url: '',
    github_url: '',
    portfolio_url: '',
  });
  const [errors, setErrors] = useState({});
  const [saveError, setSaveError] = useState(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [isEditing, setIsEditing] = useState(false);
  const [hasActiveApplications, setHasActiveApplications] = useState(false);
  const lastProfileIdRef = useRef(null);
  // CC-06: Form autosave
  const AUTOSAVE_KEY = 'placement_profile_autosave';
  const [autosaveStatus, setAutosaveStatus] = useState(''); // '', 'saving', 'saved', 'restored', 'conflict'
  const autosaveTimerRef = useRef(null);
  // P3-8: Track server-side updated_at for cross-device conflict detection
  const serverUpdatedAtRef = useRef(null);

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
        showError('Failed to load placement profile');
      } else if (data) {
        setFormData({
          cgpa: data.cgpa ?? '',
          backlog_status: data.backlog_status || 'none',
          certifications: data.certifications || [],
          // PLM-05: Expanded fields
          skills: data.skills || [],
          projects: data.projects || '',
          internship_experience: data.internship_experience || '',
          linkedin_url: data.linkedin_url || '',
          github_url: data.github_url || '',
          portfolio_url: data.portfolio_url || '',
        });
        // P3-8: Track server-side updated_at for cross-device conflict detection
        serverUpdatedAtRef.current = data.updated_at || null;
      }
      // Check for active applications (applied/in_review/shortlisted/interview_*)
      const { data: apps, error: appsError } = await fetchMyPlacementApplications(profile.id);
      if (!appsError && apps) {
        const activeStatuses = ['applied', 'in_review', 'shortlisted', 'interview_scheduled', 'interview_completed'];
        setHasActiveApplications(apps.some((a) => activeStatuses.includes(a.placement_status)));
      }
      setLoading(false);
    };
    load();
  }, [profile?.id, showError]);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
    if (errors[name]) {
      setErrors((prev) => ({ ...prev, [name]: undefined }));
    }
    if (saveError) {
      setSaveError(null);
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

  // PLM-05: Skills handler (comma-separated input)
  const handleSkillsChange = (e) => {
    const raw = e.target.value;
    const skills = raw
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean)
      .slice(0, 30);
    setFormData((prev) => ({ ...prev, skills }));
  };

  // CC-06: Restore autosaved data on mount
  // P3-8: Added cross-device conflict detection — if server data is newer than
  // the autosave, show a conflict warning instead of silently overwriting.
  useEffect(() => {
    if (!profile?.id || !isEditing) return;
    try {
      const saved = localStorage.getItem(`${AUTOSAVE_KEY}_${profile.id}`);
      if (saved) {
        const parsed = JSON.parse(saved);
        const savedTime = parsed.timestamp || 0;
        // Only restore if saved within last 30 minutes
        if (Date.now() - savedTime < 30 * 60 * 1000) {
          // P3-8: Check for cross-device conflict
          const serverUpdated = serverUpdatedAtRef.current
            ? new Date(serverUpdatedAtRef.current).getTime()
            : 0;
          if (serverUpdated && savedTime < serverUpdated) {
            // Server data is newer than autosave — another device likely saved
            setAutosaveStatus('conflict');
            // Don't overwrite — keep server data, but warn the user
          } else {
            setFormData(parsed.data);
            setAutosaveStatus('restored');
            setTimeout(() => setAutosaveStatus(''), 3000);
          }
        }
      }
    } catch (e) {
      // Ignore restore errors
    }
  }, [profile?.id, isEditing]);

  // CC-06: Autosave on form data change (debounced 2 seconds)
  useEffect(() => {
    if (!profile?.id || !isEditing) return;
    if (autosaveTimerRef.current) clearTimeout(autosaveTimerRef.current);
    autosaveTimerRef.current = setTimeout(() => {
      try {
        localStorage.setItem(
          `${AUTOSAVE_KEY}_${profile.id}`,
          JSON.stringify({ data: formData, timestamp: Date.now() })
        );
        setAutosaveStatus('saved');
        setTimeout(() => setAutosaveStatus(''), 2000);
      } catch (e) {
        // Ignore save errors (e.g., quota exceeded)
      }
    }, 2000);
    return () => {
      if (autosaveTimerRef.current) clearTimeout(autosaveTimerRef.current);
    };
  }, [formData, profile?.id, isEditing]);

  // CC-06: Clear autosave on successful submit
  const clearAutosave = () => {
    if (profile?.id) {
      try {
        localStorage.removeItem(`${AUTOSAVE_KEY}_${profile.id}`);
      } catch (e) {
        // Ignore
      }
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const validation = validateStudentPlacementProfile(formData);
    if (!validation.isValid) {
      setErrors(validation.errors);
      return;
    }

    setSaving(true);
    setSaveError(null);
    const payload = {
      profile_id: profile.id,
      cgpa: formData.cgpa === '' ? null : Number(formData.cgpa),
      backlog_status: formData.backlog_status,
      certifications: formatCertificationsForDb(formData.certifications),
      // PLM-05: Expanded fields
      skills: Array.isArray(formData.skills) ? formData.skills : [],
      projects: formData.projects || null,
      internship_experience: formData.internship_experience || null,
      linkedin_url: formData.linkedin_url || null,
      github_url: formData.github_url || null,
      portfolio_url: formData.portfolio_url || null,
    };

    try {
      const { error: upsertError } = await upsertStudentPlacementProfile(payload);
      if (upsertError) {
        setSaving(false);
        setSaveError(`Failed to save placement profile: ${upsertError.message}`);
        showError(`Failed to save placement profile: ${upsertError.message}`);
        return;
      }

      const complete = isPlacementProfileComplete({
        cgpa: payload.cgpa,
        backlog_status: payload.backlog_status,
      });

      // Best-effort update of the profile-level completion flag.
      // Failure here should not block the primary save or keep the form locked.
      const { error: profileUpdateError } = await updatePlacementProfileComplete(profile.id, complete);
      if (profileUpdateError) {
        // eslint-disable-next-line no-console
        console.warn('Failed to update placement_profile_complete flag:', profileUpdateError.message);
      }

      showSuccess('Placement profile saved');
      clearAutosave();
      setIsEditing(false);
    } catch (err) {
      const message = err?.message || 'Unexpected error while saving';
      setSaveError(`Failed to save placement profile: ${message}`);
      showError(`Failed to save placement profile: ${message}`);
    } finally {
      setSaving(false);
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
          {hasActiveApplications && (
            <div
              data-testid="cgpa-update-warning"
              className="rounded-md bg-yellow-50 border border-yellow-200 p-3 text-sm text-yellow-800"
            >
              Note: Updating your CGPA will affect your eligibility for future drives. Existing applications will not be affected.
            </div>
          )}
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

          {/* PLM-05: Expanded placement profile fields */}
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Skills (comma-separated, max 30)
            </label>
            <input
              type="text"
              name="skills"
              value={Array.isArray(formData.skills) ? formData.skills.join(', ') : ''}
              onChange={handleSkillsChange}
              placeholder="e.g. Python, React, Data Analysis, Leadership"
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              data-testid="placement-skills-input"
            />
            <p className="text-xs text-gray-500 mt-1">Separate each skill with a comma.</p>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Projects (brief description of notable projects)
            </label>
            <textarea
              name="projects"
              value={formData.projects}
              onChange={handleChange}
              rows={3}
              placeholder="e.g. Built a full-stack e-commerce platform using React and Node.js..."
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              data-testid="placement-projects-input"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Internship / Work Experience
            </label>
            <textarea
              name="internship_experience"
              value={formData.internship_experience}
              onChange={handleChange}
              rows={3}
              placeholder="e.g. Software Engineering Intern at Google (Summer 2025) - Worked on..."
              className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              data-testid="placement-internship-input"
            />
          </div>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">LinkedIn URL</label>
              <input
                type="url"
                name="linkedin_url"
                value={formData.linkedin_url}
                onChange={handleChange}
                placeholder="https://linkedin.com/in/..."
                className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">GitHub URL</label>
              <input
                type="url"
                name="github_url"
                value={formData.github_url}
                onChange={handleChange}
                placeholder="https://github.com/..."
                className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Portfolio URL</label>
              <input
                type="url"
                name="portfolio_url"
                value={formData.portfolio_url}
                onChange={handleChange}
                placeholder="https://..."
                className="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
              />
            </div>
          </div>

          {saveError && (
            <div className="rounded-md bg-red-50 p-3 text-sm text-red-700" data-testid="placement-profile-save-error">
              {saveError}
            </div>
          )}

          <div className="flex justify-between items-center">
            {/* CC-06: Autosave status indicator */}
            <div className="text-xs text-gray-500" data-testid="autosave-status">
              {autosaveStatus === 'saving' && 'Auto-saving...'}
              {autosaveStatus === 'saved' && 'Auto-saved'}
              {autosaveStatus === 'restored' && 'Restored from auto-save'}
              {autosaveStatus === 'conflict' && (
                <span className="text-amber-600 font-medium">
                  ⚠ Auto-save from another device is outdated. Server data shown is newer.
                </span>
              )}
            </div>
            <div className="flex space-x-3">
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

          {/* PLM-05: Display expanded fields */}
          {formData.skills.length > 0 && (
            <div>
              <span className="text-sm text-gray-500">Skills</span>
              <div className="flex flex-wrap gap-1 mt-1">
                {formData.skills.map((skill, index) => (
                  <span key={index} className="px-2 py-0.5 rounded-full text-xs bg-indigo-50 text-indigo-700">{skill}</span>
                ))}
              </div>
            </div>
          )}
          {formData.projects && (
            <div>
              <span className="text-sm text-gray-500">Projects</span>
              <p className="text-sm text-gray-900 whitespace-pre-wrap">{formData.projects}</p>
            </div>
          )}
          {formData.internship_experience && (
            <div>
              <span className="text-sm text-gray-500">Internship / Work Experience</span>
              <p className="text-sm text-gray-900 whitespace-pre-wrap">{formData.internship_experience}</p>
            </div>
          )}
          {(formData.linkedin_url || formData.github_url || formData.portfolio_url) && (
            <div>
              <span className="text-sm text-gray-500">Links</span>
              <div className="flex flex-wrap gap-3 mt-1">
                {formData.linkedin_url && <a href={formData.linkedin_url} target="_blank" rel="noopener noreferrer" className="text-sm text-indigo-600 hover:text-indigo-800">LinkedIn</a>}
                {formData.github_url && <a href={formData.github_url} target="_blank" rel="noopener noreferrer" className="text-sm text-indigo-600 hover:text-indigo-800">GitHub</a>}
                {formData.portfolio_url && <a href={formData.portfolio_url} target="_blank" rel="noopener noreferrer" className="text-sm text-indigo-600 hover:text-indigo-800">Portfolio</a>}
              </div>
            </div>
          )}
        </div>
      )}
    </div>
  );
}

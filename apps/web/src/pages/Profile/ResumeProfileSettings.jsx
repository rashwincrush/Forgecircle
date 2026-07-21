import React, { useState, useEffect } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import { toast } from 'react-hot-toast';
import ProfileResume from '../../components/Auth/ProfileResume';

/**
 * Resume Profile Settings page.
 * Allows users to manage their resume files (user_resumes) and
 * job preference profile (resume_profiles) independently of the
 * job application flow.
 *
 * Route: /profile/resume
 */
export default function ResumeProfileSettings() {
  const { user } = useAuth();
  const [isLoading, setIsLoading] = useState(true);
  const [isSaving, setIsSaving] = useState(false);
  const [existingProfile, setExistingProfile] = useState(null);

  const [formData, setFormData] = useState({
    portfolioLink: '',
    linkedinProfile: '',
    desiredJobTitles: '',
    desiredIndustries: '',
    preferredLocations: '',
    willingToRelocate: false,
    jobAlertActive: true,
    jobAlertFrequency: 'daily',
    jobAlertKeywords: '',
  });

  const alertFrequencies = [
    { value: 'daily', label: 'Daily' },
    { value: 'weekly', label: 'Weekly' },
    { value: 'immediate', label: 'Immediate' },
  ];

  useEffect(() => {
    const fetchProfile = async () => {
      if (!user) {
        setIsLoading(false);
        return;
      }
      try {
        const { data, error } = await supabase
          .from('resume_profiles')
          .select('*')
          .eq('user_id', user.id)
          .single();

        if (error && error.code !== 'PGRST116') throw error;

        if (data) {
          setExistingProfile(data);
          setFormData({
            portfolioLink: data.portfolio_link || '',
            linkedinProfile: data.linkedin_profile || '',
            desiredJobTitles: (data.desired_job_titles || []).join(', '),
            desiredIndustries: (data.desired_industries || []).join(', '),
            preferredLocations: (data.preferred_locations || []).join(', '),
            willingToRelocate: data.willing_to_relocate || false,
            jobAlertActive: data.job_alert_active !== false,
            jobAlertFrequency: data.job_alert_frequency || 'daily',
            jobAlertKeywords: (data.job_alert_keywords || []).join(', '),
          });
        }
      } catch (err) {
        toast.error('Could not load resume profile: ' + err.message);
      } finally {
        setIsLoading(false);
      }
    };
    fetchProfile();
  }, [user]);

  const handleChange = (e) => {
    const { name, value, type, checked } = e.target;
    setFormData((prev) => ({ ...prev, [name]: type === 'checkbox' ? checked : value }));
  };

  const handleSave = async (e) => {
    e.preventDefault();
    if (!user) return;
    setIsSaving(true);
    try {
      const payload = {
        user_id: user.id,
        portfolio_link: formData.portfolioLink || null,
        linkedin_profile: formData.linkedinProfile || null,
        desired_job_titles: formData.desiredJobTitles
          ? formData.desiredJobTitles.split(',').map((s) => s.trim()).filter(Boolean)
          : [],
        desired_industries: formData.desiredIndustries
          ? formData.desiredIndustries.split(',').map((s) => s.trim()).filter(Boolean)
          : [],
        preferred_locations: formData.preferredLocations
          ? formData.preferredLocations.split(',').map((s) => s.trim()).filter(Boolean)
          : [],
        willing_to_relocate: formData.willingToRelocate,
        job_alert_active: formData.jobAlertActive,
        job_alert_frequency: formData.jobAlertFrequency,
        job_alert_keywords: formData.jobAlertKeywords
          ? formData.jobAlertKeywords.split(',').map((s) => s.trim()).filter(Boolean)
          : [],
        updated_at: new Date().toISOString(),
      };

      if (existingProfile) {
        const { error } = await supabase
          .from('resume_profiles')
          .update(payload)
          .eq('user_id', user.id);
        if (error) throw error;
      } else {
        const { error } = await supabase
          .from('resume_profiles')
          .insert(payload);
        if (error) throw error;
      }

      toast.success('Resume profile saved successfully.');
    } catch (err) {
      toast.error('Failed to save: ' + err.message);
    } finally {
      setIsSaving(false);
    }
  };

  if (isLoading) {
    return (
      <div className="max-w-3xl mx-auto p-6">
        <div className="animate-pulse space-y-4">
          <div className="h-8 bg-gray-200 rounded w-1/3" />
          <div className="h-32 bg-gray-100 rounded" />
          <div className="h-32 bg-gray-100 rounded" />
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-3xl mx-auto p-6 space-y-6">
      <div>
        <h1 className="text-2xl font-semibold text-gray-900">Resume & Job Preferences</h1>
        <p className="mt-1 text-sm text-gray-600">
          Manage your resume files and job preference profile. These settings power job alerts and application pre-fill.
        </p>
      </div>

      {/* Resume files section */}
      <div className="rounded-lg border border-gray-200 bg-white p-4">
        <h2 className="text-lg font-semibold text-gray-900 mb-3">Resume Files</h2>
        <ProfileResume />
      </div>

      {/* Job preferences form */}
      <form onSubmit={handleSave} className="rounded-lg border border-gray-200 bg-white p-4 space-y-4">
        <h2 className="text-lg font-semibold text-gray-900">Job Preferences</h2>

        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <label htmlFor="portfolioLink" className="block text-sm font-medium text-gray-700">Portfolio Link</label>
            <input
              id="portfolioLink"
              type="url"
              name="portfolioLink"
              value={formData.portfolioLink}
              onChange={handleChange}
              placeholder="https://your-portfolio.com"
              className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
            />
          </div>
          <div>
            <label htmlFor="linkedinProfile" className="block text-sm font-medium text-gray-700">LinkedIn Profile</label>
            <input
              id="linkedinProfile"
              type="url"
              name="linkedinProfile"
              value={formData.linkedinProfile}
              onChange={handleChange}
              placeholder="https://linkedin.com/in/username"
              className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
            />
          </div>
        </div>

        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <label htmlFor="desiredJobTitles" className="block text-sm font-medium text-gray-700">Desired Job Titles</label>
            <input
              id="desiredJobTitles"
              type="text"
              name="desiredJobTitles"
              value={formData.desiredJobTitles}
              onChange={handleChange}
              placeholder="Software Engineer, Product Manager"
              className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
            />
            <p className="mt-1 text-xs text-gray-500">Comma-separated</p>
          </div>
          <div>
            <label htmlFor="desiredIndustries" className="block text-sm font-medium text-gray-700">Desired Industries</label>
            <input
              id="desiredIndustries"
              type="text"
              name="desiredIndustries"
              value={formData.desiredIndustries}
              onChange={handleChange}
              placeholder="Technology, Finance, Healthcare"
              className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
            />
            <p className="mt-1 text-xs text-gray-500">Comma-separated</p>
          </div>
        </div>

        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <label htmlFor="preferredLocations" className="block text-sm font-medium text-gray-700">Preferred Locations</label>
            <input
              id="preferredLocations"
              type="text"
              name="preferredLocations"
              value={formData.preferredLocations}
              onChange={handleChange}
              placeholder="Bangalore, Mumbai, Remote"
              className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
            />
            <p className="mt-1 text-xs text-gray-500">Comma-separated</p>
          </div>
          <div>
            <label htmlFor="jobAlertKeywords" className="block text-sm font-medium text-gray-700">Job Alert Keywords</label>
            <input
              id="jobAlertKeywords"
              type="text"
              name="jobAlertKeywords"
              value={formData.jobAlertKeywords}
              onChange={handleChange}
              placeholder="React, Python, Leadership"
              className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
            />
            <p className="mt-1 text-xs text-gray-500">Comma-separated</p>
          </div>
        </div>

        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <label htmlFor="jobAlertFrequency" className="block text-sm font-medium text-gray-700">Job Alert Frequency</label>
            <select
              id="jobAlertFrequency"
              name="jobAlertFrequency"
              value={formData.jobAlertFrequency}
              onChange={handleChange}
              className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
            >
              {alertFrequencies.map((f) => (
                <option key={f.value} value={f.value}>{f.label}</option>
              ))}
            </select>
          </div>
          <div className="flex items-end gap-4">
            <label htmlFor="willingToRelocate" className="flex items-center gap-2 text-sm">
              <input
                id="willingToRelocate"
                type="checkbox"
                name="willingToRelocate"
                checked={formData.willingToRelocate}
                onChange={handleChange}
                className="rounded border-gray-300"
              />
              Willing to relocate
            </label>
            <label htmlFor="jobAlertActive" className="flex items-center gap-2 text-sm">
              <input
                id="jobAlertActive"
                type="checkbox"
                name="jobAlertActive"
                checked={formData.jobAlertActive}
                onChange={handleChange}
                className="rounded border-gray-300"
              />
              Job alerts active
            </label>
          </div>
        </div>

        <div className="flex justify-end">
          <button
            type="submit"
            disabled={isSaving}
            className="rounded-md bg-blue-600 px-6 py-2 text-sm font-semibold text-white hover:bg-blue-700 disabled:opacity-50"
          >
            {isSaving ? 'Saving...' : 'Save Preferences'}
          </button>
        </div>
      </form>
    </div>
  );
}

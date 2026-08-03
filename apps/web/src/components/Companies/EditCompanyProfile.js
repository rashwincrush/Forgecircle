import React, { useState, useEffect, useCallback } from 'react';
import { ensureEmployerCompany, getCompanyById, uploadCompanyLogo, updateCompany } from '../../api/companies';
import { getCurrentUser, updateProfile } from '../../api/auth';
import { buildCompanyLogoPath } from '../../utils/storagePath';
import { useNotification } from '../../hooks/useNotification';
import { stripExifAndResize } from '../../utils/imageProcessing';
import { getFileExtension } from '../../utils/blockedExtensions';
import { validateImageFile } from '../../utils/fileValidation';
import { sanitizeUrl } from '../../utils/sanitize';
import { BuildingOfficeIcon, GlobeAltIcon, PhotoIcon } from '@heroicons/react/24/outline';
import EmployerGuard from '../Auth/EmployerGuard';

const EditCompanyProfileContent = ({ user }) => {
  const [company, setCompany] = useState(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [formData, setFormData] = useState({
    name: '',
    website: '',
    industry: '',
    location: '',
    company_size: '',
    description: '',
    contact_email: '',
    founded_year: '',
    linkedin_url: '',
  });
  const [logoFile, setLogoFile] = useState(null);
  const [logoPreview, setLogoPreview] = useState(null);
  const { showSuccess, showError } = useNotification();

  const fetchCompanyProfile = useCallback(async () => {
    if (!user) return;

    try {
      setLoading(true);
      // The existing SECURITY DEFINER RPC ensures the employer has a company row and returns its
      // id, avoiding the recursive RLS policy on company_team_members that otherwise causes a 500.
      const companyId = await ensureEmployerCompany();
      if (!companyId) {
        throw new Error('No company associated with this account.');
      }

      // P2-SEC: Select only needed company columns for edit form
      const companyData = await getCompanyById(
        companyId,
        'id, name, industry, description, website, location, logo_url, public_profile, contact_email, size, founded_year, linkedin_url, created_at'
      );

      setCompany(companyData);
      setFormData({
        name: companyData.name || '',
        website: companyData.website || '',
        industry: companyData.industry || '',
        location: companyData.location || '',
        company_size: companyData.company_size || '',
        description: companyData.description || '',
        contact_email: companyData.contact_email || '',
        founded_year: companyData.founded_year || '',
        linkedin_url: companyData.linkedin_url || '',
      });
      setLogoPreview(companyData.logo_url);
    } catch (error) {
      showError(error.message);
    } finally {
      setLoading(false);
    }
  }, [user, showError]);

  useEffect(() => {
    fetchCompanyProfile();
  }, [fetchCompanyProfile]);

  const handleInputChange = (e) => {
    const { name, value } = e.target;
    setFormData(prev => ({ ...prev, [name]: value }));
  };

  const handleFileChange = async (e) => {
    if (e.target.files && e.target.files[0]) {
      const file = e.target.files[0];

      const ACCEPT = ['image/jpeg', 'image/png', 'image/webp'];
      const MAX = 2 * 1024 * 1024; // 2MB
      if (!ACCEPT.includes(file.type)) {
        showError('Please upload a JPG, PNG, or WebP image.');
        return;
      }
      // Magic bytes validation — prevent forged uploads
      const magicCheck = await validateImageFile(file);
      if (!magicCheck.valid) {
        showError('This file is not a valid image. Please upload a JPG, PNG, or WebP file.');
        return;
      }
      if (file.size > MAX) {
        showError('Logo image must be 2 MB or smaller.');
        return;
      }

      // Strip EXIF metadata before storing for upload
      const processedFile = await stripExifAndResize(file);
      setLogoFile(processedFile);
      const previewUrl = URL.createObjectURL(processedFile);
      setLogoPreview(previewUrl);
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setSaving(true);

    try {
      // Validate website URL to prevent javascript: and other dangerous schemes
      if (formData.website) {
        const { valid, error: urlError } = sanitizeUrl(formData.website, ['http', 'https']);
        if (!valid) {
          throw new Error(urlError || 'Invalid website URL');
        }
      }

      let logoUrl = company.logo_url;

      if (logoFile) {
        const tenantId = company?.tenant_id;
        if (!tenantId) throw new Error('Tenant not resolved for company logo upload');
        const fileExt = getFileExtension(logoFile.name);
        const fileName = `${Date.now()}.${fileExt}`;
        const filePath = buildCompanyLogoPath(tenantId, company.id, fileName);

        logoUrl = await uploadCompanyLogo(logoFile, filePath);
      }

      // Only send fields that exist on the companies table
      // company_size lives on profiles, not companies
      const { company_size, ...companyFields } = formData;
      await updateCompany(company.id, { ...companyFields, logo_url: logoUrl });

      // Update company_size on profiles (separate table)
      if (company_size !== undefined) {
        const currentUser = await getCurrentUser();
        if (currentUser) {
          await updateProfile(currentUser.id, { company_size });
        }
      }

      showSuccess('Profile updated successfully!');
      fetchCompanyProfile(); // Refresh data
    } catch (error) {
      showError(`Error updating profile: ${error.message}`);
    } finally {
      setSaving(false);
    }
  };

  if (loading) return <div className="text-center p-8">Loading company profile...</div>;

  return (
    <div className="max-w-4xl mx-auto p-6 bg-white rounded-lg shadow-md">
      <h1 className="text-2xl font-bold text-gray-800 mb-6">Edit Company Profile</h1>
      <form onSubmit={handleSubmit} className="space-y-6">
        <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
          <div className="md:col-span-1">
            <label htmlFor="logo" className="block text-sm font-medium text-gray-700">Company Logo</label>
            <div className="mt-1 flex flex-col items-center space-y-4">
              {logoPreview ? (
                <img src={logoPreview} alt="Logo Preview" className="w-32 h-32 rounded-full object-cover" />
              ) : (
                <div className="w-32 h-32 rounded-full bg-gray-100 flex items-center justify-center">
                  <PhotoIcon className="w-16 h-16 text-gray-400" />
                </div>
              )}
              <input type="file" id="logo" onChange={handleFileChange} className="text-sm" />
              <p className="text-xs text-gray-500 mt-1">Recommended square logo, JPG/PNG/WebP, up to 2 MB.</p>
            </div>
          </div>
          <div className="md:col-span-2 space-y-6">
            <div>
              <label htmlFor="name" className="block text-sm font-medium text-gray-700">Company Name</label>
              <div className="mt-1 relative rounded-md shadow-sm">
                <div className="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                  <BuildingOfficeIcon className="h-5 w-5 text-gray-400" />
                </div>
                <input type="text" name="name" id="name" value={formData.name} onChange={handleInputChange} className="block w-full rounded-md border-gray-300 pl-10 focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm" placeholder="Solutions Inc." />
              </div>
            </div>
            <div>
              <label htmlFor="website" className="block text-sm font-medium text-gray-700">Website</label>
              <div className="mt-1 relative rounded-md shadow-sm">
                 <div className="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                  <GlobeAltIcon className="h-5 w-5 text-gray-400" />
                </div>
                <input type="url" name="website" id="website" value={formData.website} onChange={handleInputChange} className="block w-full rounded-md border-gray-300 pl-10 focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm" placeholder="https://www.solutions.com" />
              </div>
            </div>
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
          <div>
            <label htmlFor="industry" className="block text-sm font-medium text-gray-700">Industry</label>
            <input type="text" name="industry" id="industry" value={formData.industry} onChange={handleInputChange} className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm" placeholder="e.g., Industry" />
          </div>
          <div>
            <label htmlFor="location" className="block text-sm font-medium text-gray-700">Location</label>
            <input type="text" name="location" id="location" value={formData.location} onChange={handleInputChange} className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm" placeholder="e.g., Chennai, India" />
          </div>
          <div>
            <label htmlFor="company_size" className="block text-sm font-medium text-gray-700">Company Size</label>
            <select id="company_size" name="company_size" value={formData.company_size} onChange={handleInputChange} className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm">
              <option>1-10 employees</option>
              <option>11-50 employees</option>
              <option>51-200 employees</option>
              <option>201-500 employees</option>
              <option>501-1000 employees</option>
              <option>1001+ employees</option>
            </select>
          </div>
        </div>

        {/* P2-3: Added missing fields that were fetched but never shown */}
        <div className="space-y-6">
          <div>
            <label htmlFor="description" className="block text-sm font-medium text-gray-700">Description</label>
            <textarea name="description" id="description" value={formData.description} onChange={handleInputChange} rows={3} className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm" placeholder="Brief company description..." />
          </div>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            <div>
              <label htmlFor="contact_email" className="block text-sm font-medium text-gray-700">Contact Email</label>
              <input type="email" name="contact_email" id="contact_email" value={formData.contact_email} onChange={handleInputChange} className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm" placeholder="contact@company.com" />
            </div>
            <div>
              <label htmlFor="founded_year" className="block text-sm font-medium text-gray-700">Founded Year</label>
              <input type="number" name="founded_year" id="founded_year" value={formData.founded_year} onChange={handleInputChange} min="1800" max="2100" className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm" placeholder="e.g., 2015" />
            </div>
            <div>
              <label htmlFor="linkedin_url" className="block text-sm font-medium text-gray-700">LinkedIn URL</label>
              <input type="url" name="linkedin_url" id="linkedin_url" value={formData.linkedin_url} onChange={handleInputChange} className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm" placeholder="https://linkedin.com/company/..." />
            </div>
          </div>
        </div>

        <div className="flex justify-end pt-4">
          <button
            type="submit"
            disabled={saving}
            aria-busy={saving}
            className="inline-flex items-center justify-center rounded-md border border-transparent bg-ocean-600 py-2 px-4 text-sm font-medium text-white shadow-sm hover:bg-ocean-700 focus:outline-none focus:ring-2 focus:ring-ocean-500 focus:ring-offset-2 disabled:bg-gray-400 disabled:cursor-not-allowed"
          >
            {saving && (
              <svg className="animate-spin -ml-1 mr-2 h-4 w-4 text-white" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" aria-hidden="true">
                <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
                <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
              </svg>
            )}
            {saving ? 'Saving...' : 'Save Changes'}
          </button>
        </div>
      </form>
    </div>
  );
};

export default function EditCompanyProfile(props) {
  // Guard-before-fetch: only render content when EmployerGuard says OK
  return (
    <EmployerGuard strict={true}>
      {({ hasAccess, loading }) => {
        if (loading) return <div className="text-center p-8">Validating access...</div>;
        if (!hasAccess) return null; // Strict guard will redirect
        return <EditCompanyProfileContent {...props} />;
      }}
    </EmployerGuard>
  );
}

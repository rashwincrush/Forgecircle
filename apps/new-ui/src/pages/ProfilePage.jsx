import { useState, useEffect } from 'react';
import { useAuth } from '@/contexts/AuthContext';
import { supabase } from '@/lib/supabase';
import { useToast } from '@/components/Toast';
import { User, Mail, MapPin, Briefcase, GraduationCap, Save, Edit3 } from 'lucide-react';

function Field({ label, name, icon: Icon, value, type = 'text', disabled, onChange }) {
  return (
    <div>
      <label className="mb-1 block text-sm font-medium text-gray-700">{label}</label>
      <div className="relative">
        {Icon && <Icon className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />}
        <input
          type={type}
          name={name}
          value={value || ''}
          onChange={onChange}
          disabled={disabled}
          className={`w-full rounded-lg border border-gray-300 py-2 ${Icon ? 'pl-10' : 'pl-3'} pr-3 text-sm disabled:bg-gray-50 focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500`}
        />
      </div>
    </div>
  );
}

export default function ProfilePage() {
  const { user, profile, updateProfile } = useAuth();
  const toast = useToast();
  const [editing, setEditing] = useState(false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState(null);
  const [success, setSuccess] = useState(false);
  const [formData, setFormData] = useState({});

  useEffect(() => {
    if (profile) {
      setFormData({
        first_name: profile.first_name || '',
        last_name: profile.last_name || '',
        bio: profile.bio || '',
        current_company: profile.current_company || '',
        current_position: profile.current_position || '',
        location: profile.location || '',
        linkedin_url: profile.linkedin_url || '',
        website_url: profile.website_url || '',
      });
    }
  }, [profile]);

  const handleChange = (e) => {
    setFormData({ ...formData, [e.target.name]: e.target.value });
  };

  const handleSave = async () => {
    setSaving(true);
    setError(null);
    setSuccess(false);
    try {
      if (formData.first_name && formData.first_name.length > 100) {
        setError('First name must be under 100 characters.');
        setSaving(false);
        return;
      }
      if (formData.last_name && formData.last_name.length > 100) {
        setError('Last name must be under 100 characters.');
        setSaving(false);
        return;
      }
      if (formData.current_company && formData.current_company.length > 200) {
        setError('Company name must be under 200 characters.');
        setSaving(false);
        return;
      }
      if (formData.current_position && formData.current_position.length > 200) {
        setError('Position must be under 200 characters.');
        setSaving(false);
        return;
      }
      if (formData.location && formData.location.length > 200) {
        setError('Location must be under 200 characters.');
        setSaving(false);
        return;
      }
      const urlFields = { linkedin_url: formData.linkedin_url, website_url: formData.website_url };
      for (const [field, value] of Object.entries(urlFields)) {
        if (value && value.trim()) {
          try {
            const parsed = new URL(value);
            if (!['http:', 'https:'].includes(parsed.protocol)) {
              throw new Error(`${field} must be http or https`);
            }
            if (parsed.protocol === 'http:' && parsed.hostname !== 'localhost' && parsed.hostname !== '127.0.0.1') {
              throw new Error('Use https:// for external URLs');
            }
            if (field === 'linkedin_url' && parsed.hostname && !parsed.hostname.includes('linkedin.com')) {
              throw new Error('LinkedIn URL must be a linkedin.com domain');
            }
            if (parsed.hostname.length > 253) {
              throw new Error('URL hostname too long');
            }
          } catch (err) {
            setError(err.message || `Invalid URL for ${field.replace('_', ' ')}. Must start with http:// or https://`);
            setSaving(false);
            return;
          }
        }
      }
      if (formData.bio && formData.bio.length > 5000) {
        setError('Bio must be under 5000 characters.');
        setSaving(false);
        return;
      }
      const prevData = { ...formData };
      updateProfile(formData);
      setSuccess(true);
      setEditing(false);
      const { err } = await supabase
        .from('profiles')
        .update(formData)
        .eq('id', user.id);
      if (err) {
        updateProfile(prevData);
        throw err;
      }
      setTimeout(() => setSuccess(false), 3000);
      toast.success('Profile updated successfully!');
    } catch (e) {
      setError(e.message || 'Failed to update profile');
      toast.error('Failed to update profile');
    } finally {
      setSaving(false);
    }
  };

  if (!profile) {
    return (
      <div className="flex justify-center py-12">
        <div className="h-8 w-8 animate-spin rounded-full border-4 border-brand-200 border-t-brand-600" />
      </div>
    );
  }

  return (
    <div>
      <div className="mb-6 flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">My Profile</h1>
          <p className="mt-1 text-sm text-gray-600">View and update your information</p>
        </div>
        {!editing ? (
          <button
            onClick={() => setEditing(true)}
            className="flex items-center gap-2 rounded-lg border border-gray-300 px-4 py-2 text-sm font-medium text-gray-600 transition hover:bg-gray-50"
          >
            <Edit3 className="h-4 w-4" />
            Edit Profile
          </button>
        ) : (
          <div className="flex gap-2">
            <button
              onClick={() => setEditing(false)}
              className="rounded-lg border border-gray-300 px-4 py-2 text-sm font-medium text-gray-600 transition hover:bg-gray-50"
            >
              Cancel
            </button>
            <button
              onClick={handleSave}
              disabled={saving}
              className="flex items-center gap-2 rounded-lg bg-brand-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-brand-700 disabled:opacity-60"
            >
              <Save className="h-4 w-4" />
              {saving ? 'Saving...' : 'Save'}
            </button>
          </div>
        )}
      </div>

      {error && <div className="mb-4 rounded-lg bg-red-50 p-3 text-sm text-red-700">{error}</div>}
      {success && <div className="mb-4 rounded-lg bg-green-50 p-3 text-sm text-green-700">Profile updated successfully!</div>}

      {/* Avatar + name header */}
      <div className="mb-6 flex items-center gap-4 rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
        {profile.avatar_url ? (
          <img src={profile.avatar_url} alt="" className="h-20 w-20 rounded-full object-cover" />
        ) : (
          <div className="flex h-20 w-20 items-center justify-center rounded-full bg-brand-100 text-2xl font-semibold text-brand-700">
            {(profile.first_name?.[0] || '?').toUpperCase()}
          </div>
        )}
        <div>
          <h2 className="text-xl font-bold text-gray-900">
            {profile.full_name || `${profile.first_name} ${profile.last_name}`}
          </h2>
          <p className="text-sm text-gray-500">{user?.email}</p>
          {profile.graduation_year && (
            <p className="mt-1 text-sm text-gray-500">Class of {profile.graduation_year}</p>
          )}
        </div>
      </div>

      {/* Editable fields */}
      <div className="grid grid-cols-1 gap-6 rounded-xl border border-gray-200 bg-white p-6 shadow-sm sm:grid-cols-2">
        <Field label="First Name" name="first_name" icon={User} value={formData.first_name} disabled={!editing} onChange={handleChange} />
        <Field label="Last Name" name="last_name" icon={User} value={formData.last_name} disabled={!editing} onChange={handleChange} />
        <Field label="Current Position" name="current_position" icon={Briefcase} value={formData.current_position} disabled={!editing} onChange={handleChange} />
        <Field label="Current Company" name="current_company" icon={Briefcase} value={formData.current_company} disabled={!editing} onChange={handleChange} />
        <Field label="Location" name="location" icon={MapPin} value={formData.location} disabled={!editing} onChange={handleChange} />
        <Field label="LinkedIn URL" name="linkedin_url" icon={Mail} value={formData.linkedin_url} type="url" disabled={!editing} onChange={handleChange} />
        <Field label="Website" name="website_url" icon={GraduationCap} value={formData.website_url} type="url" disabled={!editing} onChange={handleChange} />
        <div className="sm:col-span-2">
          <label className="mb-1 block text-sm font-medium text-gray-700">Bio</label>
          <textarea
            name="bio"
            value={formData.bio || ''}
            onChange={handleChange}
            disabled={!editing}
            rows={4}
            className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm disabled:bg-gray-50 focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
          />
        </div>
      </div>
    </div>
  );
}

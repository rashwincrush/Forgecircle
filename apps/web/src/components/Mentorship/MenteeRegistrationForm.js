import React, { useState, useEffect, useCallback, useMemo } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { useNotification } from '../common/NotificationCenter';
import { useBeforeUnload } from '../../hooks/useBeforeUnload';
import { XMarkIcon, PlusIcon } from '@heroicons/react/24/outline';

const MenteeRegistrationForm = () => {
  const navigate = useNavigate();
  const notification = useNotification();
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);

  const initialFormData = {
    career_direction: '',
    career_goals: '',
    areas_seeking_mentorship: [],
    specific_skills_to_develop: [],
    areas_to_excel_in: [],
    preferred_mentor_characteristics: '',
    time_commitment_available: '',
    preferred_communication_method: '',
    statement_of_expectations: '',
    help_needed: '',
    mentor_visibility_consent: false,
  };

  const [formData, setFormData] = useState(initialFormData);
  const [isDirty, setIsDirty] = useState(false);
  const [currentAreaTag, setCurrentAreaTag] = useState('');
  const [currentSkillTag, setCurrentSkillTag] = useState('');
  const [currentExcelTag, setCurrentExcelTag] = useState('');

  useBeforeUnload(isDirty);

  // Profile completeness calculation
  const profileCompleteness = useMemo(() => {
    const checks = [
      { key: 'career_direction', label: 'Career direction', filled: !!(formData.career_direction && formData.career_direction.trim()) },
      { key: 'career_goals', label: 'Mentorship goals', filled: !!(formData.career_goals && formData.career_goals.trim()) },
      { key: 'areas_seeking_mentorship', label: 'Areas of interest', filled: formData.areas_seeking_mentorship.length > 0 },
      { key: 'specific_skills_to_develop', label: 'Topics to learn', filled: formData.specific_skills_to_develop.length > 0 },
      { key: 'preferred_mentor_characteristics', label: 'Preferred mentor domains', filled: !!(formData.preferred_mentor_characteristics && formData.preferred_mentor_characteristics.trim()) },
      { key: 'time_commitment_available', label: 'Availability', filled: !!(formData.time_commitment_available && formData.time_commitment_available.toString().trim()) },
      { key: 'preferred_communication_method', label: 'Preferred session format', filled: !!(formData.preferred_communication_method && formData.preferred_communication_method.trim()) },
      { key: 'statement_of_expectations', label: 'Statement of expectations', filled: !!(formData.statement_of_expectations && formData.statement_of_expectations.trim()) },
    ];
    const filledCount = checks.filter((c) => c.filled).length;
    const percentage = Math.round((filledCount / checks.length) * 100);
    const missing = checks.filter((c) => !c.filled).map((c) => c.label);
    return { percentage, filledCount, total: checks.length, missing, checks };
  }, [formData]);

  const fetchUserAndProfile = useCallback(async (sessionUser) => {
    try {
      const { data: menteeProfile, error } = await supabase
        .from('mentee_profiles')
        .select('id, user_id, goals, experience, preferred_mentor_domains, status, created_at, updated_at')
        .eq('user_id', sessionUser.id)
        .single();

      if (error && error.code !== 'PGRST116') throw error; // Ignore 'no rows found' error

      if (menteeProfile) {
        setFormData({
          ...initialFormData,
          ...menteeProfile,
          areas_seeking_mentorship: Array.isArray(menteeProfile.areas_seeking_mentorship) ? menteeProfile.areas_seeking_mentorship : [],
          specific_skills_to_develop: Array.isArray(menteeProfile.specific_skills_to_develop) ? menteeProfile.specific_skills_to_develop : [],
          areas_to_excel_in: Array.isArray(menteeProfile.areas_to_excel_in) ? menteeProfile.areas_to_excel_in : [],
          mentor_visibility_consent: !!menteeProfile.mentor_visibility_consent,
        });
        notification.showSuccess('Existing mentee profile loaded for editing.');
      }
    } catch (error) {
      notification.showError(`Failed to load mentee profile: ${error.message}`);
    } finally {
      setLoading(false);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [notification]);

  useEffect(() => {
    const checkSession = async () => {
      const { data: { session } } = await supabase.auth.getSession();
      if (!session) {
        navigate('/login', { state: { from: '/register-mentee' } });
        notification.showWarning('You must be logged in to register as a mentee.');
      } else {
        setUser(session.user);
        fetchUserAndProfile(session.user);
      }
    };
    checkSession();
  }, [navigate, notification, fetchUserAndProfile]);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData(prev => ({ ...prev, [name]: value }));
    setIsDirty(true);
  };

  const handleTagInput = (type, value, setValue, addTag) => {
    setValue(value);
    if (value.endsWith(',')) {
      addTag(type, value.slice(0, -1));
      setValue('');
    }
  };

  const addTag = (type, tag) => {
    const trimmedTag = tag.trim();
    if (trimmedTag && !formData[type].includes(trimmedTag)) {
      setFormData(prev => ({ ...prev, [type]: [...prev[type], trimmedTag] }));
    }
  };

  const removeTag = (type, tagToRemove) => {
    setFormData(prev => ({
      ...prev,
      [type]: formData[type].filter(tag => tag !== tagToRemove),
    }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!user) {
      notification.showError('User session not found. Please log in again.');
      return;
    }

    if (formData.areas_seeking_mentorship.length === 0 || formData.specific_skills_to_develop.length === 0) {
      notification.showError('Please add at least one area of mentorship and one skill to develop.');
      return;
    }

    setSaving(true);

    const profileData = {
      ...formData,
      user_id: user.id,
      time_commitment_available: formData.time_commitment_available ? parseInt(formData.time_commitment_available, 10) : null,
    };

    try {
      const { error } = await supabase
        .from('mentee_profiles')
        .upsert(profileData, { onConflict: 'user_id' });

      if (error) throw error;

      notification.showSuccess('Mentee profile saved successfully!');
      setIsDirty(false);
      navigate('/mentorship?tab=profile');
    } catch (error) {
      notification.showError(`Failed to save profile: ${error.message}`);
    } finally {
      setSaving(false);
    }
  };

  if (loading) {
    return <div className="flex justify-center items-center h-screen"><p>Loading form...</p></div>;
  }

  const renderTagInput = (label, type, value, setValue, addTag) => (
    <div>
      <label className="form-label">{label} <span className="text-red-500">*</span></label>
      <div className="flex items-center gap-2 mt-1">
        <input
          type="text"
          value={value}
          onChange={(e) => handleTagInput(type, e.target.value, setValue, addTag)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') {
              e.preventDefault();
              addTag(type, value);
              setValue('');
            }
          }}
          className="form-input flex-grow"
          placeholder="Type and press Enter or comma"
        />
        <button type="button" onClick={() => { addTag(type, value); setValue(''); }} className="btn-secondary p-2.5">
          <PlusIcon className="h-5 w-5" />
        </button>
      </div>
      <div className="mt-2 flex flex-wrap gap-2">
        {formData[type].map((tag, index) => (
          <span key={index} className="flex items-center gap-2 bg-blue-100 text-blue-800 text-sm font-medium px-3 py-1 rounded-full">
            {tag}
            <button type="button" onClick={() => removeTag(type, tag)} className="text-blue-500 hover:text-blue-700">
              <XMarkIcon className="h-4 w-4" />
            </button>
          </span>
        ))}
      </div>
    </div>
  );

  return (
    <div className="page-container">
      <div className="max-w-4xl mx-auto bg-white p-8 rounded-lg shadow-md">
        <h1 className="form-title">Mentee Profile</h1>
        <p className="form-subtitle">Share your learning goals and preferences to find the right mentor.</p>

        {/* Profile Completeness Meter */}
        <div className="mt-6 bg-slate-50 rounded-lg border border-slate-200 p-4">
          <div className="flex items-center justify-between mb-2">
            <div>
              <strong className="text-sm font-semibold text-slate-900">Profile completeness</strong>
              {profileCompleteness.missing.length > 0 && (
                <span className="block text-xs text-slate-500 mt-0.5">
                  Add {profileCompleteness.missing[0]} to improve match quality.
                </span>
              )}
            </div>
            <strong className={`text-lg font-bold ${
              profileCompleteness.percentage >= 80 ? 'text-emerald-600' :
              profileCompleteness.percentage >= 50 ? 'text-amber-600' :
              'text-slate-500'
            }`}>
              {profileCompleteness.percentage}%
            </strong>
          </div>
          <div className="h-2 w-full bg-slate-200 rounded-full overflow-hidden">
            <div
              className={`h-full rounded-full transition-all duration-300 ${
                profileCompleteness.percentage >= 80 ? 'bg-emerald-500' :
                profileCompleteness.percentage >= 50 ? 'bg-amber-400' :
                'bg-slate-400'
              }`}
              style={{ width: `${profileCompleteness.percentage}%` }}
              aria-label={`${profileCompleteness.percentage}% complete`}
            />
          </div>
          {profileCompleteness.percentage < 100 && (
            <div className="mt-3 flex flex-wrap gap-1.5">
              {profileCompleteness.missing.slice(0, 4).map((label) => (
                <span
                  key={label}
                  className="inline-flex items-center rounded-full bg-white px-2 py-0.5 text-xs font-medium text-slate-600 border border-slate-200"
                >
                  {label}
                </span>
              ))}
            </div>
          )}
        </div>

        <form onSubmit={handleSubmit} className="mt-8 space-y-6">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            {/* Career Direction */}
            <div className="md:col-span-2">
              <label htmlFor="career_direction" className="form-label">Career Direction</label>
              <textarea id="career_direction" name="career_direction" value={formData.career_direction} onChange={handleChange} rows="3" maxLength={500} className="form-input" placeholder="What career direction are you pursuing? (e.g., Software Engineering, Product Management, Data Science)"></textarea>
              <p className="text-xs text-slate-500 mt-1">This is your learning intent, not your expertise.</p>
            </div>

            {/* Career Goals */}
            <div className="md:col-span-2">
              <label htmlFor="career_goals" className="form-label">Mentorship Goals</label>
              <textarea id="career_goals" name="career_goals" value={formData.career_goals} onChange={handleChange} rows="4" maxLength={1000} className="form-input" placeholder="Describe your short-term and long-term mentorship goals."></textarea>
            </div>

            {/* Areas Seeking Mentorship (areas of interest) */}
            {renderTagInput('Areas of Interest', 'areas_seeking_mentorship', currentAreaTag, setCurrentAreaTag, addTag)}

            {/* Specific Skills to Develop (topics to learn) */}
            {renderTagInput('Topics to Learn', 'specific_skills_to_develop', currentSkillTag, setCurrentSkillTag, addTag)}

            {/* Areas to Excel In */}
            {renderTagInput('Areas to Excel In', 'areas_to_excel_in', currentExcelTag, setCurrentExcelTag, addTag)}

            {/* Preferred Mentor Characteristics (preferred mentor domains) */}
            <div>
              <label htmlFor="preferred_mentor_characteristics" className="form-label">Preferred Mentor Domains</label>
              <input type="text" id="preferred_mentor_characteristics" name="preferred_mentor_characteristics" value={formData.preferred_mentor_characteristics} onChange={handleChange} maxLength={500} className="form-input" placeholder="e.g., Industry, experience, communication style"/>
            </div>

            {/* Time Commitment (availability) */}
            <div>
              <label htmlFor="time_commitment_available" className="form-label">Availability (hours/week)</label>
              <input type="number" id="time_commitment_available" name="time_commitment_available" value={formData.time_commitment_available} onChange={handleChange} className="form-input" placeholder="e.g., 2"/>
            </div>

            {/* Preferred Communication Method (preferred session format) */}
            <div>
              <label htmlFor="preferred_communication_method" className="form-label">Preferred Session Format</label>
              <select id="preferred_communication_method" name="preferred_communication_method" value={formData.preferred_communication_method} onChange={handleChange} className="form-input">
                <option value="">Select a format</option>
                <option value="video_call">Video Call</option>
                <option value="email">Email</option>
                <option value="messaging">Messaging App</option>
                <option value="in_person">In-person</option>
              </select>
            </div>

            {/* What I Need Help With */}
            <div className="md:col-span-2">
              <label htmlFor="help_needed" className="form-label">What I Need Help With</label>
              <textarea id="help_needed" name="help_needed" value={formData.help_needed} onChange={handleChange} rows="3" maxLength={1000} className="form-input" placeholder="Describe specific challenges or questions you need guidance on."></textarea>
            </div>

            {/* Statement of Expectations */}
            <div className="md:col-span-2">
              <label htmlFor="statement_of_expectations" className="form-label">Statement of Expectations</label>
              <textarea id="statement_of_expectations" name="statement_of_expectations" value={formData.statement_of_expectations} onChange={handleChange} rows="4" maxLength={1000} className="form-input" placeholder="What do you hope to gain from this mentorship?"></textarea>
            </div>

            {/* Consent */}
            <div className="md:col-span-2">
              <label className="flex items-start gap-3 cursor-pointer select-none">
                <input
                  type="checkbox"
                  name="mentor_visibility_consent"
                  checked={formData.mentor_visibility_consent}
                  onChange={(e) => {
                    setFormData(prev => ({ ...prev, mentor_visibility_consent: e.target.checked }));
                    setIsDirty(true);
                  }}
                  className="mt-1 h-5 w-5"
                />
                <span className="text-sm text-slate-700">
                  <span className="font-medium">Consent: Allow approved mentors to view my profile</span>
                  <br />
                  <span className="text-slate-500">When enabled, approved mentors can see your career direction, goals, areas of interest, and help needed when reviewing your mentorship request. Disable to keep your profile private.</span>
                </span>
              </label>
            </div>
          </div>

          {/* Before you request checklist */}
          <div className="mt-8 bg-slate-50 rounded-lg border border-slate-200 p-5">
            <h3 className="text-sm font-semibold text-slate-900 mb-3">Before you request</h3>
            <div className="space-y-2">
              <div className="flex items-center gap-3">
                <span className={`flex-shrink-0 w-5 h-5 rounded-full flex items-center justify-center text-xs font-bold ${
                  profileCompleteness.percentage >= 50 ? 'bg-emerald-100 text-emerald-700' : 'bg-slate-200 text-slate-400'
                }`}>
                  {profileCompleteness.percentage >= 50 ? '✓' : '1'}
                </span>
                <div>
                  <strong className="text-sm text-slate-700">Profile started</strong>
                  <small className="block text-xs text-slate-500">Add your goals and areas of interest</small>
                </div>
              </div>
              <div className="flex items-center gap-3">
                <span className={`flex-shrink-0 w-5 h-5 rounded-full flex items-center justify-center text-xs font-bold ${
                  profileCompleteness.percentage >= 80 ? 'bg-emerald-100 text-emerald-700' : 'bg-slate-200 text-slate-400'
                }`}>
                  {profileCompleteness.percentage >= 80 ? '✓' : '2'}
                </span>
                <div>
                  <strong className="text-sm text-slate-700">Profile detailed</strong>
                  <small className="block text-xs text-slate-500">Helps mentors decide if they're a fit</small>
                </div>
              </div>
              <div className="flex items-center gap-3">
                <span className="flex-shrink-0 w-5 h-5 rounded-full flex items-center justify-center text-xs font-bold bg-slate-200 text-slate-400">
                  3
                </span>
                <div>
                  <strong className="text-sm text-slate-700">Send a focused request</strong>
                  <small className="block text-xs text-slate-500">Share why a specific mentor is a fit</small>
                </div>
              </div>
            </div>
          </div>

          <div className="flex justify-end pt-4">
            <Link to="/mentorship?tab=profile" className="btn-secondary mr-4">Cancel</Link>
            <button type="submit" disabled={saving} className="btn-primary">
              {saving ? 'Saving...' : 'Save Profile'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

export default MenteeRegistrationForm;

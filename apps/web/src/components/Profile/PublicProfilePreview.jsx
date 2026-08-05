import React, { useState, useEffect } from 'react';
import PropTypes from 'prop-types';
import { EyeIcon, InformationCircleIcon } from '@heroicons/react/24/outline';
import { supabase } from '../../utils/supabase';
import { loadProfileSocialLinks } from '../../services/socialLinks';
import { sanitizeUrl } from '../../utils/sanitize';
import logger from '../../utils/logger';

/**
 * PublicProfilePreview - Shows how the user's profile appears to others
 *
 * Fetches from directory_profiles_public to show exactly what others see.
 * Includes a banner explaining this is a preview.
 *
 * @param {Object} props
 * @param {string} props.userId - Current user's ID to preview
 */
export default function PublicProfilePreview({ userId }) {
  const [publicProfile, setPublicProfile] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    if (!userId) {
      setLoading(false);
      return;
    }

    const fetchPublicProfile = async () => {
      setLoading(true);
      setError(null);

      try {
        const { data, error: supabaseError } = await supabase
          .from('directory_profiles_public')
          .select('*')
          .eq('id', userId)
          .maybeSingle();

        if (supabaseError) {
          logger.error('Error fetching public profile preview:', supabaseError);
          setError('Unable to load public profile view.');
          return;
        }

        if (!data) {
          // User's profile isn't in the public directory yet
          setError('not_public');
          return;
        }

        setPublicProfile(data);
      } catch (err) {
        logger.error('Unexpected error fetching public profile:', err);
        setError('Unable to load public profile view.');
      } finally {
        setLoading(false);
      }
    };

    fetchPublicProfile();
  }, [userId]);

  if (loading) {
    return (
      <div className="max-w-4xl mx-auto p-6">
        <div className="bg-ocean-50 border border-ocean-200 rounded-lg p-4 mb-6">
          <div className="flex items-center gap-3">
            <EyeIcon className="w-5 h-5 text-ocean-600" aria-hidden="true" />
            <p className="text-ocean-800 font-medium">Loading public profile preview...</p>
          </div>
        </div>
        <div className="animate-pulse space-y-4">
          <div className="h-32 bg-gray-200 rounded-lg" />
          <div className="h-64 bg-gray-200 rounded-lg" />
        </div>
      </div>
    );
  }

  if (error === 'not_public') {
    return (
      <div className="max-w-4xl mx-auto p-6">
        <div className="bg-slate-50 border border-slate-200 rounded-lg p-4 mb-6">
          <div className="flex items-start gap-3">
            <InformationCircleIcon className="w-5 h-5 text-slate-600 mt-0.5" aria-hidden="true" />
            <div>
              <p className="text-slate-800 font-medium">Your profile isn't public yet</p>
              <p className="text-slate-700 text-sm mt-1">
                Your profile will appear in the directory once approved. This preview will be available then.
              </p>
            </div>
          </div>
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="max-w-4xl mx-auto p-6">
        <div className="bg-red-50 border border-red-200 rounded-lg p-4 mb-6">
          <div className="flex items-center gap-3">
            <InformationCircleIcon className="w-5 h-5 text-red-600" aria-hidden="true" />
            <p className="text-red-800">{error}</p>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-7xl mx-auto">
      {/* Preview Banner */}
      <div className="bg-ocean-50 border border-ocean-200 rounded-lg p-4 mb-6">
        <div className="flex items-start gap-3">
          <EyeIcon className="w-5 h-5 text-ocean-600 mt-0.5" aria-hidden="true" />
          <div className="flex-1">
            <p className="text-ocean-800 font-medium">Public Profile Preview</p>
            <p className="text-ocean-700 text-sm mt-0.5">
              This is how your profile appears to others in the Alumni Directory.
              Contact details are only visible to your connections.
            </p>
          </div>
        </div>
      </div>

      {/* Render the AlumniProfile with the public data */}
      {/* We use a key to force re-render when data changes */}
      <AlumniProfilePreviewContainer profileData={publicProfile} />
    </div>
  );
}

PublicProfilePreview.propTypes = {
  userId: PropTypes.string.isRequired,
};

/**
 * AlumniProfilePreviewContainer - Wraps AlumniProfile for preview mode
 *
 * Uses the public profile data fetched from directory_profiles_public.
 */
function AlumniProfilePreviewContainer({ profileData }) {
  // Transform directory_profiles_public data to match AlumniProfile expectations
  const transformedData = {
    ...profileData,
    // Ensure all expected fields are present
    name: profileData.full_name || 'Unknown',
    graduationYear: profileData.graduation_year ?? profileData.expected_graduation_year ?? profileData.batch_year ?? null,
    currentPosition: profileData.current_job_title ?? profileData.current_position ?? 'Not specified',
    company: profileData.company_name ?? 'Not specified',
    avatar: profileData.avatar_url || null,
    verified: profileData.is_verified || false,
  };

  // We'll render a simplified view since AlumniProfile expects URL params
  // This is a read-only preview using the same components as the directory
  return (
    <PublicProfileView data={transformedData} originalData={profileData} />
  );
}

/**
 * PublicProfileView - Simplified profile view matching AlumniProfile layout
 */
function PublicProfileView({ data, originalData }) {
  const [socialLinks, setSocialLinks] = useState({});

  useEffect(() => {
    const loadSocialLinks = async () => {
      try {
        const links = await loadProfileSocialLinks(data.id);
        setSocialLinks(links || {});
      } catch (err) {
        logger.error('Error loading social links for preview:', err);
      }
    };

    if (data.id) {
      loadSocialLinks();
    }
  }, [data.id]);

  // Compute display values
  const name = data.full_name || `${data.first_name || ''} ${data.last_name || ''}`.trim() || 'Unknown';
  const location = data.location || 'Not specified';
  const position = data.current_job_title || data.current_position || 'Position not specified';
  const company = data.company_name || 'Company not specified';

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
      {/* Hero Section */}
      <div className="bg-gradient-to-r from-ocean-600 to-ocean-800 rounded-2xl p-6 sm:p-8 text-white mb-6">
        <div className="flex flex-col sm:flex-row items-center space-y-4 sm:space-y-0 sm:space-x-6">
          <div className="h-24 w-24 rounded-full border-4 border-white/30 bg-white/10 flex items-center justify-center overflow-hidden">
            {data.avatar_url ? (
              <img
                src={data.avatar_url}
                alt={name}
                className="h-full w-full object-cover"
              />
            ) : (
              <span className="text-3xl font-bold text-white/80">
                {name.charAt(0).toUpperCase()}
              </span>
            )}
          </div>
          <div className="text-center sm:text-left">
            <h1 className="text-2xl sm:text-3xl font-bold">{name}</h1>
            <p className="text-ocean-100 mt-1">
              {position} at {company}
            </p>
            <p className="text-ocean-200 text-sm mt-1">
              {data.degree_program || data.degree_department || 'Alumni'}
            </p>
          </div>
        </div>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Main Content */}
        <div className="lg:col-span-2 space-y-6">
          {/* About */}
          <div className="bg-white rounded-xl border border-slate-200 shadow-sm p-6">
            <h2 className="text-lg font-semibold text-slate-900 mb-4">About</h2>
            {data.about ? (
              <p className="text-slate-700 whitespace-pre-wrap">{data.about}</p>
            ) : (
              <div>
                <p className="text-slate-500 italic">No bio added yet.</p>
                <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                  Edit your profile to add a short bio that visitors will see.
                </div>
              </div>
            )}
          </div>

          {/* Experience */}
          <div className="bg-white rounded-xl border border-slate-200 shadow-sm p-6">
            <h2 className="text-lg font-semibold text-slate-900 mb-4">Experience</h2>
            {originalData.work_experience && originalData.work_experience.length > 0 ? (
              <div className="space-y-4">
                {originalData.work_experience.map((exp, index) => (
                  <div key={exp.id || `exp-${index}`} className="border-l-2 border-ocean-200 pl-4">
                    <p className="font-medium text-slate-900">{exp.title}</p>
                    <p className="text-slate-600">{exp.company}</p>
                    <p className="text-slate-500 text-sm">{exp.duration}</p>
                  </div>
                ))}
              </div>
            ) : (
              <div>
                <p className="text-slate-500 italic">No work experience added yet.</p>
                <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                  Add your work experience in profile settings to showcase your career journey.
                </div>
              </div>
            )}
          </div>

          {/* Education */}
          <div className="bg-white rounded-xl border border-slate-200 shadow-sm p-6">
            <h2 className="text-lg font-semibold text-slate-900 mb-4">Education</h2>
            {originalData.education && originalData.education.length > 0 ? (
              <div className="space-y-4">
                {originalData.education.map((edu, index) => (
                  <div key={edu.id || `edu-${index}`} className="flex items-start">
                    <div className="flex-shrink-0">
                      <div className="h-10 w-10 rounded-full bg-ocean-100 flex items-center justify-center">
                        <span className="text-ocean-600 font-semibold">🎓</span>
                      </div>
                    </div>
                    <div className="ml-4">
                      <p className="font-medium text-slate-900">{edu.degree}</p>
                      <p className="text-slate-600">{edu.institution}</p>
                      <p className="text-slate-500 text-sm">{edu.year}</p>
                    </div>
                  </div>
                ))}
              </div>
            ) : (
              <p className="text-slate-500 italic">No education information available.</p>
            )}
          </div>
        </div>

        {/* Sidebar */}
        <div className="space-y-6">
          {/* Contact Info - Always shows as locked in preview */}
          <div className="bg-white rounded-xl border border-slate-200 shadow-sm p-6">
            <h3 className="text-lg font-semibold text-slate-900 mb-4">Contact Information</h3>
            <div className="space-y-3">
              <div className="flex items-center text-slate-700">
                <span className="text-sm">📍</span>
                <span className="ml-2">{location}</span>
              </div>

              {/* Show locked contact info for preview */}
              <div className="flex items-center space-x-3 text-sm text-slate-600 mt-4 pt-4 border-t border-slate-100">
                <div className="flex h-9 w-9 items-center justify-center rounded-full bg-slate-100 text-slate-500">
                  <span role="img" aria-label="Locked">🔒</span>
                </div>
                <div>
                  <p className="font-medium text-slate-800">Contact details locked</p>
                  <p className="text-xs text-slate-500">Others must connect to view email and phone.</p>
                </div>
              </div>
            </div>
          </div>

          {/* Social Links */}
          {Object.values(socialLinks).some(link => link) && (
            <div className="bg-white rounded-xl border border-slate-200 shadow-sm p-6">
              <h3 className="text-lg font-semibold text-slate-900 mb-4">Social Links</h3>
              <div className="space-y-2">
                {Object.entries(socialLinks).map(([platform, rawUrl]) => {
                  const sanitized = sanitizeUrl(rawUrl);
                  const url = sanitized.valid ? sanitized.url : null;
                  return url && (
                    <a
                      key={platform}
                      href={url}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="flex items-center text-ocean-600 hover:text-ocean-700 text-sm"
                    >
                      <span className="mr-2">🔗</span>
                      {platform.charAt(0).toUpperCase() + platform.slice(1)}
                    </a>
                  );
                })}
              </div>
            </div>
          )}

          {/* Skills */}
          {originalData.skills && originalData.skills.length > 0 && (
            <div className="bg-white rounded-xl border border-slate-200 shadow-sm p-6">
              <h3 className="text-lg font-semibold text-slate-900 mb-4">Skills</h3>
              <div className="flex flex-wrap gap-2">
                {originalData.skills.map((skill, index) => (
                  <span
                    key={`skill-${index}`}
                    className="px-3 py-1 bg-ocean-100 text-ocean-800 rounded-full text-sm font-medium"
                  >
                    {skill}
                  </span>
                ))}
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

AlumniProfilePreviewContainer.propTypes = {
  profileData: PropTypes.object.isRequired,
};

PublicProfileView.propTypes = {
  data: PropTypes.object.isRequired,
  originalData: PropTypes.object.isRequired,
};

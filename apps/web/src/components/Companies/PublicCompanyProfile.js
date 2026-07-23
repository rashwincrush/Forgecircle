import React, { useState, useEffect } from 'react';
import { useParams, Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';
import { sanitizeUrl } from '../../utils/sanitize';

const PublicCompanyProfile = () => {
  const { id } = useParams();
  const { user, isAdmin } = useAuth();
  const [company, setCompany] = useState(null);
  const [jobPostings, setJobPostings] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    fetchCompanyData();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id]); // fetchCompanyData defined in component body, stable

  const fetchCompanyData = async () => {
    try {
      setLoading(true);
      setError(null);

      // Fetch company details
      // P2-SEC: Select only public-safe columns for public profile view
      const { data: companyData, error: companyError } = await supabase
        .from('companies')
        .select('id, name, industry, description, website, location, logo_url, public_profile, size, founded_year, linkedin_url')
        .eq('id', id)
        .single();

      if (companyError) throw companyError;

      if (!companyData) {
        setError('Company not found');
        setLoading(false);
        return;
      }

      // Only allow public, non-deleted profiles to be viewed unless the viewer is the owner or an admin
      if (companyData.is_deleted ||
          (!companyData.is_public &&
           (!user || (user.id !== companyData.created_by && !isAdmin)))) {
        setError('This company profile is private');
        setLoading(false);
        return;
      }

      setCompany(companyData);

      // Fetch jobs for this company
      const { data: jobData, error: jobError } = await supabase
        .from('jobs')
        .select('id, title, location, job_type, skills, status, logo_url')
        .eq('company_id', id)
        .eq('status', 'published')
        .order('created_at', { ascending: false });

      if (!jobError) {
        setJobPostings(jobData || []);
      }

      setLoading(false);
    } catch (err) {
      logger.error('Error fetching company data:', err);
      setError('Failed to load company profile');
      setLoading(false);
    }
  };

  if (loading) {
    return (
      <div className="flex justify-center items-center min-h-[60vh]">
        <div className="h-10 w-10 rounded-full border-4 border-ocean-200 border-t-ocean-600 animate-spin" />
      </div>
    );
  }

  if (error) {
    return (
      <div className="max-w-4xl mx-auto py-8 px-4">
        <div className="rounded-lg bg-red-50 border border-red-200 p-4 text-sm text-red-700">
          {error}
        </div>
        <div className="mt-4">
          <Link to="/companies" className="inline-flex items-center rounded-lg border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700 hover:bg-slate-50">
            Back to Companies
          </Link>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-4xl mx-auto py-8 px-4">
      {/* Cover and Logo Section */}
      <div className="rounded-2xl overflow-hidden mb-6 bg-white shadow-sm">
        <div className="h-36 sm:h-44 md:h-52 bg-ocean-600 relative flex items-end">
          {/* Company Logo */}
          <div className="absolute bottom-[-30px] sm:bottom-[-36px] md:bottom-[-40px] left-4 sm:left-6 md:left-10">
            {company.logo_url ? (
              <img
                src={company.logo_url}
                alt={company.name}
                className="w-18 h-18 sm:w-24 sm:h-24 md:w-28 md:h-28 rounded-full border-4 border-white bg-white object-cover"
              />
            ) : (
              <div className="w-18 h-18 sm:w-24 sm:h-24 md:w-28 md:h-28 rounded-full border-4 border-white bg-white flex items-center justify-center text-2xl font-bold text-ocean-600">
                {company.name.charAt(0)}
              </div>
            )}
          </div>

          {/* Edit Button (if owner) */}
          {user && (user.id === company.created_by || isAdmin) && (
            <div className="absolute top-4 right-4">
              <Link
                to="/company/edit"
                className="inline-flex items-center rounded-lg bg-white px-3 py-1.5 text-sm font-medium text-ocean-700 hover:bg-slate-50"
              >
                Edit Profile
              </Link>
            </div>
          )}
        </div>

        <div className="p-4 sm:p-6 md:p-8 pt-12 sm:pt-14">
          <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
            <div className="md:col-span-2">
              {/* Title + Verified badge */}
              <div className="flex items-center gap-2 mb-3">
                <h1 className="text-2xl font-bold text-slate-900">
                  {company.name}
                </h1>
                {company.verification_status === 'verified' && (
                  <span className="inline-flex items-center rounded-full bg-ocean-100 px-2.5 py-0.5 text-xs font-semibold text-ocean-700">
                    Verified
                  </span>
                )}
              </div>

              {/* Info chips */}
              <div className="flex flex-wrap gap-2 mb-6">
                {company.industry && (
                  <span className="inline-flex items-center rounded-full border border-slate-300 px-3 py-1 text-xs text-slate-600">
                    {company.industry}
                  </span>
                )}
                {company.location && (
                  <span className="inline-flex items-center rounded-full border border-slate-300 px-3 py-1 text-xs text-slate-600">
                    {company.location}
                  </span>
                )}
                {company.linkedin_url && (() => { const { valid, url: safeUrl } = sanitizeUrl(company.linkedin_url); return valid && safeUrl ? (
                  <a
                    href={safeUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center rounded-full border border-slate-300 px-3 py-1 text-xs text-slate-600 hover:border-ocean-400 hover:text-ocean-600"
                  >
                    LinkedIn
                  </a>
                ) : null; })()}
              </div>

              {/* About */}
              <h2 className="text-lg font-semibold text-slate-900 mb-2">About</h2>
              <p className="text-sm text-slate-600 whitespace-pre-line mb-6">
                {company.notes || `${company.name} is a ${company.industry || 'company'} based in ${company.location || 'an undisclosed location'}.`}
              </p>

              <hr className="my-6 border-slate-200" />

              {/* Current Openings */}
              <h2 className="text-lg font-semibold text-slate-900 mb-4">Current Openings</h2>

              {jobPostings.length > 0 ? (
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  {jobPostings.map(job => (
                    <div key={job.id} className="rounded-lg border border-slate-200 p-4 hover:border-ocean-300 transition-colors">
                      <Link to={`/jobs/${job.id}`} className="text-base font-semibold text-ocean-600 hover:text-ocean-700 no-underline">
                        {job.title}
                      </Link>
                      <p className="text-xs text-slate-500 mt-1">
                        {job.location} • {job.job_type}
                      </p>
                      {job.skills && job.skills.length > 0 && (
                        <div className="flex flex-wrap gap-1 mt-2">
                          {job.skills.slice(0, 3).map((skill, index) => (
                            <span key={index} className="inline-flex items-center rounded bg-slate-100 px-2 py-0.5 text-xs text-slate-600">
                              {skill}
                            </span>
                          ))}
                          {job.skills.length > 3 && (
                            <span className="text-xs text-slate-400">
                              +{job.skills.length - 3} more
                            </span>
                          )}
                        </div>
                      )}
                    </div>
                  ))}
                </div>
              ) : (
                <div className="rounded-lg bg-ocean-50 border border-ocean-200 p-4 text-sm text-ocean-700">
                  No open positions at the moment. Check back later!
                </div>
              )}
            </div>

            {/* Sidebar */}
            <div className="md:col-span-1">
              <div className="rounded-lg border border-slate-200 p-4 mb-6">
                <h3 className="text-base font-semibold text-slate-900 mb-3">Company Information</h3>
                <ul className="space-y-2">
                  {company.website && (() => { const { valid, url: safeUrl } = sanitizeUrl(company.website); return valid && safeUrl ? (
                    <li>
                      <a
                        href={safeUrl}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="text-sm text-slate-600 hover:text-ocean-600 no-underline"
                      >
                        {company.website}
                      </a>
                    </li>
                  ) : null; })()}
                  {company.linkedin_url && (() => { const { valid, url: safeUrl } = sanitizeUrl(company.linkedin_url); return valid && safeUrl ? (
                    <li>
                      <a
                        href={safeUrl}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="text-sm text-slate-600 hover:text-ocean-600 no-underline"
                      >
                        LinkedIn
                      </a>
                    </li>
                  ) : null; })()}
                </ul>
              </div>

              {/* Call to Action */}
              <div className="mt-6 text-center">
                {jobPostings.length > 0 ? (
                  <Link
                    to={`/jobs?company=${company.id}`}
                    className="inline-flex w-full justify-center rounded-lg bg-ocean-600 px-4 py-2 text-sm font-medium text-white hover:bg-ocean-700"
                  >
                    View All {jobPostings.length} Jobs
                  </Link>
                ) : (
                  <Link
                    to="/companies"
                    className="inline-flex w-full justify-center rounded-lg border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700 hover:bg-slate-50"
                  >
                    Explore Other Companies
                  </Link>
                )}
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

export default PublicCompanyProfile;

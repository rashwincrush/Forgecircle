import React, { useState, useEffect, useCallback } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import { sanitizeUrl } from '../../utils/sanitize';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import { LoadingSpinner, EmptyState } from '../shared/ListStates';
import { ErrorBoundary } from '../shared/ErrorBoundary';
import CompanyTeamManagement from '../Jobs/CompanyTeamManagement';
import {
  CheckBadgeIcon,
  ArrowRightIcon,
} from '@heroicons/react/24/outline';

// ─── Stat Item ───
const StatItem = ({ value, label }) => (
  <div className="text-center">
    <p className="text-xl sm:text-2xl font-bold fc-heading">{value}</p>
    <p className="text-xs fc-muted mt-1">{label}</p>
  </div>
);

// ─── Job Row ───
const JobRow = ({ job, navigate }) => (
  <div
    className="flex items-center justify-between py-3 px-4 rounded-xl bg-[var(--fc-surface-soft)] mb-2 cursor-pointer hover:bg-[var(--fc-primary-soft)] transition-colors"
    onClick={() => navigate(`/jobs/${job.id}`)}
  >
    <div className="min-w-0">
      <p className="text-sm font-semibold fc-heading truncate">{job.title}</p>
      <p className="text-xs fc-muted">
        {job.location || 'Remote'} · {job.job_type || 'Full-time'}
      </p>
    </div>
    <div className="flex items-center gap-3 flex-shrink-0">
      <span className="fc-pill text-xs">
        {job._applicantCount ?? 0} apps
      </span>
      <ArrowRightIcon className="w-4 h-4 fc-muted" />
    </div>
  </div>
);

// ─── Main EmployerCompanyProfile ───
const EmployerCompanyProfile = () => {
  const { user, profile, isBlocked } = useAuth();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(true);
  const [company, setCompany] = useState(null);
  const [jobs, setJobs] = useState([]);
  const [team, setTeam] = useState([]);

  const employerId = user?.id;

  const fetchCompanyData = useCallback(async () => {
    if (!employerId) return;
    setLoading(true);
    try {
      // Ensure company exists and get its ID
      const { data: companyId, error: ensureError } = await supabase.rpc('ensure_employer_company');
      if (ensureError) throw ensureError;
      if (!companyId) {
        setLoading(false);
        return;
      }

      // Fetch company details
      const { data: companyData, error: companyError } = await supabase
        .from('companies')
        .select('*')
        .eq('id', companyId)
        .single();
      if (companyError) throw companyError;
      setCompany(companyData);

      // Fetch jobs for this company
      const { data: employerJobs, error: jobsError } = await supabase
        .from('jobs')
        .select('id, title, location, job_type, status')
        .or(`posted_by.eq.${employerId},created_by.eq.${employerId},user_id.eq.${employerId}`)
        .order('created_at', { ascending: false });
      if (jobsError) logger.warn('Failed to fetch employer jobs:', jobsError);
      setJobs(employerJobs || []);

      // Fetch team members via RPC to avoid recursive RLS on company_team_members
      // (Direct table access causes 500 errors — see EditCompanyProfile.js for the same pattern)
      const { data: teamData, error: teamError } = await supabase.rpc('get_company_team_members', {
        p_company_id: companyId,
      });
      if (teamError) logger.warn('Failed to fetch team:', teamError);

      const mappedTeam = (teamData || []).map(m => ({
        id: m.id,
        name: m.full_name ||
          [m.first_name, m.last_name].filter(Boolean).join(' ') ||
          'Team member',
        email: m.email || '',
        role: m.role || 'Member',
      }));
      setTeam(mappedTeam);
    } catch (err) {
      logger.error('EmployerCompanyProfile: Failed to fetch:', err);
      toast.error('Failed to load company profile.');
    } finally {
      setLoading(false);
    }
  }, [employerId]);

  useEffect(() => {
    fetchCompanyData();
  }, [fetchCompanyData]);

  if (loading) return <LoadingSpinner message="Loading company profile..." />;

  if (!company) {
    return (
      <ErrorBoundary>
        <div className="max-w-5xl mx-auto px-4 py-6">
          <h1 className="text-2xl font-bold fc-heading mb-4">Company Profile</h1>
          <EmptyState
            iconType="jobs"
            title="No company profile"
            description="Complete your company profile to attract better candidates."
            actionLabel="Set Up Company"
            onAction={() => navigate('/company/edit')}
          />
        </div>
      </ErrorBoundary>
    );
  }

  // No tabs — single page with sections (Company Details + Hiring Team inline)

  if (isBlocked) {
    return (
      <div className="flex items-center justify-center min-h-[50vh] px-4">
        <div className="text-center max-w-md">
          <h2 className="text-lg font-semibold text-gray-900 mb-2">Access restricted</h2>
          <p className="text-sm text-gray-500">Your account is currently restricted. Please contact an administrator for assistance.</p>
        </div>
      </div>
    );
  }

  return (
    <ErrorBoundary>
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-6">
        {/* Breadcrumb */}
        <p className="text-sm fc-muted mb-2">Company Details</p>

        {/* Company banner */}
        <div className="fc-card p-4 sm:p-6 mt-2">
          <div className="flex flex-col sm:flex-row items-start gap-4">
            {/* Logo */}
            <div
              className="w-20 h-20 rounded-2xl flex items-center justify-center flex-shrink-0"
              style={{ background: company.logo_url ? 'transparent' : 'var(--fc-accent-teal, #55B5A6)' }}
            >
              {company.logo_url ? (
                <img src={company.logo_url} alt={company.name} className="w-full h-full rounded-2xl object-cover" />
              ) : (
                <span className="text-2xl font-bold text-white">
                  {(company.name || 'C').charAt(0).toUpperCase()}
                </span>
              )}
            </div>
            <div className="flex-1 min-w-0">
              <div className="flex flex-wrap items-center gap-2">
                <h1 className="text-xl sm:text-2xl font-bold fc-heading">{company.name || 'Your Company'}</h1>
                {company.verification_status === 'verified' && (
                  <span className="fc-pill" style={{ background: 'var(--fc-success-soft)', color: 'var(--fc-success-text)' }}>
                    <CheckBadgeIcon className="w-4 h-4 inline mr-1" />
                    Verified
                  </span>
                )}
              </div>
              {company.website && (() => {
                const safeWebsite = sanitizeUrl(company.website);
                return safeWebsite.valid && safeWebsite.url && (
                <a
                  href={safeWebsite.url}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="text-sm mt-1 block hover:underline"
                  style={{ color: 'var(--fc-accent-teal, #55B5A6)' }}
                >
                  {safeWebsite.url}
                </a>
                );
              })()}
              <p className="text-sm fc-muted mt-1">
                {company.location || 'Location not set'}
                {profile?.company_size && ` · ${profile.company_size}`}
              </p>
            </div>
            <div className="flex flex-col sm:flex-row items-center gap-2 flex-shrink-0 w-full sm:w-auto">
              {company.id && (
                <Link
                  to={`/companies/${company.id}`}
                  className="fc-btn-secondary px-4 py-2 text-sm flex items-center gap-2"
                  title="Preview how candidates see your company"
                >
                  <ArrowRightIcon className="w-4 h-4" />
                  Preview Public Profile
                </Link>
              )}
              <Link
                to="/company/edit"
                className="fc-btn-primary px-4 py-2 text-sm flex items-center gap-2"
              >
                Edit Profile
              </Link>
            </div>
          </div>
        </div>

        {/* ─── Section: About ─── */}
        {(company.industry || company.website) && (
          <div className="fc-card p-4 sm:p-6 mt-6">
            <h2 className="text-xl font-bold fc-heading mb-3">About</h2>
            <p className="text-sm sm:text-base fc-body">
              {company.name} is {company.industry ? `in the ${company.industry} industry` : 'a company'}
              {company.location ? ` based in ${company.location}` : ''}.
            </p>
            {company.linkedin_url && (() => {
              const safeLinkedIn = sanitizeUrl(company.linkedin_url);
              return safeLinkedIn.valid && safeLinkedIn.url && (
              <a
                href={safeLinkedIn.url}
                target="_blank"
                rel="noopener noreferrer"
                className="text-sm mt-2 inline-block hover:underline"
                style={{ color: 'var(--fc-accent-teal, #55B5A6)' }}
              >
                View on LinkedIn
              </a>
              );
            })()}
          </div>
        )}

        {/* ─── Section: Open Positions ─── */}
        <div className="fc-card p-4 sm:p-6 mt-6">
          <div className="flex flex-col sm:flex-row items-center justify-between mb-4">
            <h2 className="text-xl font-bold fc-heading">Open Positions</h2>
            <span className="fc-pill">{jobs.length} jobs</span>
          </div>
          {jobs.length === 0 ? (
            <EmptyState
              iconType="jobs"
              title="No job postings yet"
              description="Create your first job posting to attract alumni talent."
              actionLabel="Post a Job"
              onAction={() => navigate('/jobs/post')}
            />
          ) : (
            <div>
              {jobs.slice(0, 5).map(job => (
                <JobRow key={job.id} job={job} navigate={navigate} />
              ))}
              {jobs.length > 5 && (
                <Link
                  to="/jobs/manage"
                  className="block text-center text-sm font-semibold mt-3 hover:underline"
                  style={{ color: 'var(--fc-accent-teal, #55B5A6)' }}
                >
                  View all {jobs.length} jobs
                </Link>
              )}
            </div>
          )}
        </div>

        {/* ─── Section: Hiring Team (inline, full management) ─── */}
        <div className="fc-card p-4 sm:p-6 mt-6">
          <div className="flex flex-col sm:flex-row items-center justify-between mb-4">
            <h2 className="text-xl font-bold fc-heading">Hiring Team</h2>
            <span className="fc-pill">{team.length} members</span>
          </div>
          <p className="text-sm fc-muted mb-4">
            Add your hiring team members and their contact details. These contacts are visible to placement officers for coordination.
          </p>
          <CompanyTeamManagement companyId={company.id} />
        </div>

        {/* ─── Section: Stats ─── */}
        <div className="fc-card p-4 sm:p-6 mt-6">
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-4">
            <StatItem value={jobs.length} label="Open Jobs" />
            <StatItem value={jobs.filter(j => j.status === 'active').length} label="Active" />
            <StatItem value={team.length} label="Team Members" />
            <StatItem value={company.industry ? '1' : '0'} label="Industry Set" />
            <StatItem value={company.logo_url ? '1' : '0'} label="Logo Set" />
          </div>
        </div>
      </div>
    </ErrorBoundary>
  );
};

export default EmployerCompanyProfile;

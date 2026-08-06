import React, { useEffect, useState, useCallback, useMemo } from 'react';
import { Link, useNavigate, useLocation } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toFriendlyToast } from '../../utils/errors';
import { toast } from 'react-hot-toast';
import LoadingSpinner from '../common/LoadingSpinner';
import JobCard from './JobCard';
import { EmptyState } from '../shared/ListStates';
import { Breadcrumbs } from '../common/Breadcrumbs';

const MyJobPostings = () => {
  const { user, profile, isAdminLike, permissions, hasPermission } = useAuth();
  const currentUser = profile || user;
  const navigate = useNavigate();
  const location = useLocation();
  const [jobs, setJobs] = useState([]);
  const [loading, setLoading] = useState(true);

  // Determine status filter from route: /jobs/offers → 'offer', /jobs/drafts → 'draft', else 'all'
  const statusFilter = useMemo(() => {
    if (location.pathname === '/jobs/offers') return 'offer';
    if (location.pathname === '/jobs/drafts') return 'draft';
    return 'all';
  }, [location.pathname]);

  // Page title and description based on filter
  const adminView = isAdminLike;
  const canPostJobs = hasPermission?.('post:jobs') ?? !isAdminLike;
  const pageTitle = statusFilter === 'offer' ? 'Offers' : statusFilter === 'draft' ? 'Saved Drafts' : adminView ? 'All Job Postings' : 'My Job Postings';
  const pageDescription = statusFilter === 'offer'
    ? 'Jobs with active offers extended to candidates.'
    : statusFilter === 'draft'
    ? 'Jobs you saved as drafts and haven\'t published yet.'
    : adminView
    ? 'Manage all job postings in the system.'
    : 'Manage the jobs you have posted.';

  const fetchMyJobs = useCallback(async () => {
    if (!currentUser?.id) return;
    try {
      setLoading(true);
      const adminView = isAdminLike;
      let query = supabase
        .from('jobs')
        .select('*, company:companies(name)')
        .order('created_at', { ascending: false });
      // Admin-like roles see all jobs; others see only their own (posted_by, created_by, or employer_owner_id)
      if (!adminView) {
        query = query.or(`posted_by.eq.${currentUser.id},created_by.eq.${currentUser.id},employer_owner_id.eq.${currentUser.id}`);
      }
      const { data, error } = await query;
      if (error) throw error;
      const annotated = (data || []).map(job => ({
        ...job,
        __auth_user_id: currentUser.id,
        is_owner: adminView || job.posted_by === currentUser.id || job.created_by === currentUser.id || job.employer_owner_id === currentUser.id,
      }));
      setJobs(annotated);
    } catch (err) {
      logger.error('Failed to fetch my job postings:', err);
      toFriendlyToast(toast, err, 'Failed to load your job postings.');
    } finally {
      setLoading(false);
    }
  }, [currentUser?.id, isAdminLike]);

  useEffect(() => {
    fetchMyJobs();
  }, [fetchMyJobs]);

  // Filter jobs by status based on route
  const filteredJobs = useMemo(() => {
    if (statusFilter === 'all') return jobs;
    if (statusFilter === 'draft') return jobs.filter(j => j.status === 'draft');
    if (statusFilter === 'offer') return jobs.filter(j => j.status === 'active' || j.status === 'open');
    return jobs;
  }, [jobs, statusFilter]);

  if (loading) return <LoadingSpinner />;

  return (
    <div className="max-w-5xl mx-auto px-4 py-6">
      <Breadcrumbs items={[{ label: 'Home', href: '/dashboard' }, { label: 'My Job Postings' }]} />
      <div className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">{pageTitle}</h1>
          <p className="text-sm text-gray-600 mt-1">{pageDescription}</p>
        </div>
        {canPostJobs && (
        <Link
          to="/jobs/share"
          className="inline-flex items-center justify-center rounded-lg bg-[var(--fc-primary)] text-white text-sm font-semibold px-4 py-2 shadow-sm hover:bg-[var(--fc-primary-hover)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
        >
          Share an Opportunity
        </Link>
        )}
      </div>

      {filteredJobs.length === 0 ? (
        <EmptyState
          iconType="jobs"
          title={statusFilter === 'draft' ? 'No saved drafts' : statusFilter === 'offer' ? 'No active offers' : 'No job postings yet'}
          description={statusFilter === 'draft'
            ? 'Save a job as draft to come back to it later.'
            : statusFilter === 'offer'
            ? 'Jobs with extended offers will appear here.'
            : 'Share a job opportunity with your community.'}
          actionLabel={canPostJobs ? "Share an Opportunity" : undefined}
          onAction={canPostJobs ? () => navigate('/jobs/share') : undefined}
        />
      ) : (
        <div className="grid gap-4">
          {filteredJobs.map(job => (
            <JobCard key={job.id} row={job} permissions={permissions} />
          ))}
        </div>
      )}
    </div>
  );
};

export default MyJobPostings;

import React, { useEffect, useState, useCallback } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toFriendlyToast } from '../../utils/errors';
import { toast } from 'react-hot-toast';
import LoadingSpinner from '../common/LoadingSpinner';
import JobCard from './JobCard';
import { EmptyState } from '../shared/ListStates';

const MyJobPostings = () => {
  const { user, profile } = useAuth();
  const currentUser = profile || user;
  const navigate = useNavigate();
  const [jobs, setJobs] = useState([]);
  const [loading, setLoading] = useState(true);

  const fetchMyJobs = useCallback(async () => {
    if (!currentUser?.id) return;
    try {
      setLoading(true);
      const { data, error } = await supabase
        .from('jobs')
        .select('*, company:companies(name)')
        .or(`posted_by.eq.${currentUser.id},created_by.eq.${currentUser.id},user_id.eq.${currentUser.id}`)
        .order('created_at', { ascending: false });
      if (error) throw error;
      const annotated = (data || []).map(job => ({
        ...job,
        __auth_user_id: currentUser.id,
        is_owner: true,
      }));
      setJobs(annotated);
    } catch (err) {
      logger.error('Failed to fetch my job postings:', err);
      toFriendlyToast(toast, err, 'Failed to load your job postings.');
    } finally {
      setLoading(false);
    }
  }, [currentUser?.id]);

  useEffect(() => {
    fetchMyJobs();
  }, [fetchMyJobs]);

  if (loading) return <LoadingSpinner />;

  return (
    <div className="max-w-5xl mx-auto px-4 py-6">
      <div className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">My Job Postings</h1>
          <p className="text-sm text-gray-600 mt-1">Manage the jobs you have posted.</p>
        </div>
        <Link
          to="/jobs/post"
          className="inline-flex items-center justify-center rounded-lg bg-ocean-600 text-white text-sm font-semibold px-4 py-2 shadow-sm hover:bg-ocean-700 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
        >
          Post a Job
        </Link>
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
        <div className="grid gap-4">
          {jobs.map(job => (
            <JobCard key={job.id} row={job} role={currentUser?.role} />
          ))}
        </div>
      )}
    </div>
  );
};

export default MyJobPostings;

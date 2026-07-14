import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import LoadingSpinner from '../common/LoadingSpinner';
import BookmarkButton from './BookmarkButton';
import { toggleBookmarkRPC } from '../../utils/bookmarks';
import logger from '../../utils/logger';
import { BookmarkIcon as BookmarkSolid } from '@heroicons/react/24/solid';
import { BriefcaseIcon, MapPinIcon, BuildingOffice2Icon } from '@heroicons/react/24/outline';

/**
 * SavedJobsPage — Shows all jobs the current user has bookmarked.
 * Students/alumni can view and manage their saved jobs from this page.
 */
const SavedJobsPage = () => {
  const { user } = useAuth();
  const jobsEnabled = useFeatureFlag('jobs_enabled');
  const [jobs, setJobs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    const fetchSavedJobs = async () => {
      if (!user?.id) return;
      try {
        setLoading(true);
        // Fetch bookmarked job IDs
        const { data: bookmarks, error: bmError } = await supabase
          .from('job_bookmarks')
          .select('job_id, created_at')
          .eq('user_id', user.id)
          .order('created_at', { ascending: false });

        if (bmError) throw bmError;

        if (!bookmarks || bookmarks.length === 0) {
          setJobs([]);
          return;
        }

        const jobIds = bookmarks.map((b) => b.job_id);
        const bookmarkDates = {};
        bookmarks.forEach((b) => { bookmarkDates[b.job_id] = b.created_at; });

        // Fetch the actual job data
        const { data: jobRows, error: jobErr } = await supabase
          .from('jobs')
          .select('id, title, company_name, location, job_type, is_active, is_approved, is_rejected, deadline, application_deadline, expires_at, application_url, external_url, status, source_type')
          .in('id', jobIds)
          .order('created_at', { ascending: false });

        if (jobErr) throw jobErr;

        // Merge bookmark date and filter out deleted/rejected jobs
        const merged = (jobRows || []).map((job) => ({
          ...job,
          _bookmarked_at: bookmarkDates[job.id],
        }));

        setJobs(merged);
      } catch (err) {
        logger.error('Error fetching saved jobs:', err);
        setError('Failed to load your saved jobs.');
      } finally {
        setLoading(false);
      }
    };

    fetchSavedJobs();
  }, [user?.id]);

  const handleBookmark = async (jobId) => {
    try {
      await toggleBookmarkRPC(supabase, jobId);
      // Remove from list since it's no longer bookmarked
      setJobs((prev) => prev.filter((j) => j.id !== jobId));
    } catch (err) {
      logger.error('Failed to toggle bookmark:', err);
    }
  };

  if (!jobsEnabled) {
    return (
      <div className="container mx-auto px-4 py-8">
        <h1 className="text-3xl font-bold mb-6">Saved Jobs</h1>
        <p className="text-gray-500">Jobs feature is not available on your current plan.</p>
      </div>
    );
  }

  if (loading) {
    return <LoadingSpinner message="Loading your saved jobs..." />;
  }

  if (error) {
    return <div className="text-center py-10 text-red-500">{error}</div>;
  }

  return (
    <div className="container mx-auto px-4 py-8">
      <div className="flex items-center gap-3 mb-6">
        <BookmarkSolid className="w-7 h-7 text-ocean-600" />
        <h1 className="text-3xl font-bold">Saved Jobs</h1>
      </div>

      {jobs.length === 0 ? (
        <div className="text-center py-16">
          <BookmarkSolid className="w-12 h-12 text-gray-300 mx-auto mb-4" />
          <p className="text-gray-500 mb-4">You haven't saved any jobs yet.</p>
          <Link
            to="/jobs"
            className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-ocean-600 text-white text-sm font-medium hover:bg-ocean-700"
          >
            <BriefcaseIcon className="w-4 h-4" />
            Browse Jobs
          </Link>
        </div>
      ) : (
        <div className="bg-white shadow-md rounded-lg overflow-hidden">
          <ul className="divide-y divide-gray-200">
            {jobs.map((job) => {
              const isClosed = job.status === 'closed' || (!job.is_active) || (job.is_rejected === true);
              return (
                <li key={job.id} className="p-4 hover:bg-gray-50">
                  <div className="flex items-start justify-between gap-3">
                    <div className="flex-1 min-w-0">
                      <Link to={`/jobs/${job.id}`} className="block">
                        <p className="text-lg font-semibold text-blue-600 hover:text-blue-700">
                          {job.title || 'Job'}
                        </p>
                      </Link>
                      <div className="flex flex-wrap items-center gap-3 mt-1 text-sm text-gray-600">
                        {job.company_name && (
                          <span className="flex items-center gap-1">
                            <BuildingOffice2Icon className="w-4 h-4" />
                            {job.company_name}
                          </span>
                        )}
                        {job.location && (
                          <span className="flex items-center gap-1">
                            <MapPinIcon className="w-4 h-4" />
                            {job.location}
                          </span>
                        )}
                        {job._bookmarked_at && (
                          <span className="text-xs text-gray-400">
                            Saved on {new Date(job._bookmarked_at).toLocaleDateString()}
                          </span>
                        )}
                      </div>
                      {isClosed && (
                        <span className="inline-block mt-2 px-2 py-0.5 rounded-full text-xs font-medium bg-gray-100 text-gray-600">
                          No longer accepting applications
                        </span>
                      )}
                    </div>
                    <div className="flex-shrink-0 flex items-center gap-2">
                      <Link
                        to={`/jobs/${job.id}`}
                        className="px-3 py-1.5 rounded-lg border text-sm hover:bg-gray-50"
                      >
                        View
                      </Link>
                      <BookmarkButton
                        jobId={job.id}
                        isBookmarked={true}
                        handleBookmark={handleBookmark}
                      />
                    </div>
                  </div>
                </li>
              );
            })}
          </ul>
        </div>
      )}
    </div>
  );
};

export default SavedJobsPage;

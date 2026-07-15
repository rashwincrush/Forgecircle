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
import {
  ArrowRightIcon,
  BriefcaseIcon,
  BuildingOffice2Icon,
  CalendarDaysIcon,
  MapPinIcon,
} from '@heroicons/react/24/outline';

const formatSavedDate = (value) => {
  if (!value) return null;

  try {
    return new Intl.DateTimeFormat('en-GB', {
      day: 'numeric',
      month: 'short',
      year: 'numeric',
    }).format(new Date(value));
  } catch (_) {
    return null;
  }
};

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
      <div className="mx-auto max-w-5xl px-4 py-8 sm:px-6 lg:px-8">
        <h1 className="text-3xl font-bold tracking-tight text-slate-900">Saved Jobs</h1>
        <p className="mt-2 text-slate-600">Jobs feature is not available on your current plan.</p>
      </div>
    );
  }

  if (loading) {
    return <LoadingSpinner message="Loading your saved jobs..." />;
  }

  if (error) {
    return (
      <div className="mx-auto max-w-5xl px-4 py-8 sm:px-6 lg:px-8">
        <div className="rounded-2xl border border-slate-300 bg-slate-100 px-5 py-4 text-slate-900" role="alert">
          <span>{error}</span>{' '}
          <span>Refresh the page or try again in a moment.</span>
        </div>
      </div>
    );
  }

  return (
    <main className="mx-auto max-w-5xl px-4 py-8 sm:px-6 lg:px-8">
      <section className="overflow-hidden rounded-3xl border border-slate-200 bg-white px-5 py-6 shadow-sm sm:px-8">
        <div className="flex flex-col gap-5 sm:flex-row sm:items-center sm:justify-between">
          <div className="flex items-start gap-4">
            <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-slate-900 shadow-sm">
              <BookmarkSolid className="h-6 w-6 text-white" aria-hidden="true" />
            </div>
            <div>
              <p className="text-sm font-semibold text-slate-600">Your shortlist</p>
              <h1 className="mt-1 text-3xl font-bold tracking-tight text-slate-900">Saved Jobs</h1>
              <p className="mt-2 text-sm leading-6 text-slate-600">
                {jobs.length === 0
                  ? 'Keep promising opportunities here and revisit them when you are ready.'
                  : `${jobs.length} ${jobs.length === 1 ? 'opportunity' : 'opportunities'} saved for later.`}
              </p>
            </div>
          </div>
          <Link
            to="/jobs"
            className="inline-flex min-h-11 items-center justify-center gap-2 rounded-xl bg-slate-900 px-4 py-2.5 text-sm font-semibold text-white shadow-sm transition hover:bg-black focus:outline-none focus:ring-2 focus:ring-slate-900 focus:ring-offset-2"
          >
            Explore jobs
            <ArrowRightIcon className="h-4 w-4" aria-hidden="true" />
          </Link>
        </div>
      </section>

      {jobs.length === 0 ? (
        <section className="mt-6 rounded-3xl border border-dashed border-slate-300 bg-white px-6 py-16 text-center shadow-sm">
          <div className="mx-auto flex h-16 w-16 items-center justify-center rounded-2xl bg-slate-100">
            <BookmarkSolid className="h-8 w-8 text-slate-400" aria-hidden="true" />
          </div>
            <h2 className="mt-5 text-lg font-semibold text-slate-900">You haven't saved any jobs yet.</h2>
          <p className="mx-auto mt-2 max-w-sm text-sm leading-6 text-slate-600">
            Save roles you want to compare, research, or apply to later. They will appear here in one place.
          </p>
          <Link
            to="/jobs"
            className="mt-6 inline-flex min-h-11 items-center gap-2 rounded-xl bg-slate-900 px-4 py-2.5 text-sm font-semibold text-white shadow-sm transition hover:bg-black focus:outline-none focus:ring-2 focus:ring-slate-900 focus:ring-offset-2"
          >
            <BriefcaseIcon className="h-4 w-4" aria-hidden="true" />
            Browse Jobs
          </Link>
        </section>
      ) : (
        <section className="mt-6" aria-label="Saved job opportunities">
          <ul className="grid gap-4 md:grid-cols-2">
            {jobs.map((job) => {
              const isClosed = job.status === 'closed' || (!job.is_active) || (job.is_rejected === true);
              const savedDate = formatSavedDate(job._bookmarked_at);
              return (
                <li key={job.id} className="group flex min-h-56 flex-col rounded-2xl border border-slate-200 bg-white p-5 shadow-sm transition hover:-translate-y-0.5 hover:border-slate-400 hover:shadow-md">
                  <div className="flex items-start justify-between gap-4">
                    <div className="min-w-0 flex-1">
                      <Link to={`/jobs/${job.id}`} className="inline-block rounded-sm focus:outline-none focus:ring-2 focus:ring-slate-900 focus:ring-offset-2">
                        <h2 className="line-clamp-2 text-lg font-semibold leading-6 text-slate-900 transition group-hover:text-slate-600">
                          {job.title || 'Job'}
                        </h2>
                      </Link>
                      <div className="mt-3 flex flex-wrap items-center gap-x-4 gap-y-2 text-sm text-slate-600">
                        {job.company_name && (
                          <span className="inline-flex items-center gap-1.5">
                            <BuildingOffice2Icon className="h-4 w-4 text-slate-400" aria-hidden="true" />
                            {job.company_name}
                          </span>
                        )}
                        {job.location && (
                          <span className="inline-flex items-center gap-1.5">
                            <MapPinIcon className="h-4 w-4 text-slate-400" aria-hidden="true" />
                            {job.location}
                          </span>
                        )}
                        {job.job_type && (
                          <span className="rounded-full bg-slate-100 px-2.5 py-1 text-xs font-medium capitalize text-slate-700">
                            {job.job_type.replace('-', ' ')}
                          </span>
                        )}
                      </div>
                      {isClosed && (
                        <span className="mt-4 inline-flex rounded-full bg-slate-200 px-2.5 py-1 text-xs font-semibold text-slate-800">
                          No longer accepting applications
                        </span>
                      )}
                    </div>
                    <BookmarkButton
                      jobId={job.id}
                      isBookmarked={true}
                      handleBookmark={handleBookmark}
                    />
                  </div>
                  <div className="mt-auto flex items-center justify-between gap-3 border-t border-slate-100 pt-4">
                    {savedDate ? (
                      <span className="inline-flex items-center gap-1.5 text-xs font-medium text-slate-500">
                        <CalendarDaysIcon className="h-4 w-4" aria-hidden="true" />
                        Saved on {savedDate}
                      </span>
                    ) : <span />}
                    <Link
                      to={`/jobs/${job.id}`}
                      className="inline-flex min-h-10 items-center gap-1.5 rounded-lg px-3 py-2 text-sm font-semibold text-slate-900 transition hover:bg-slate-100 focus:outline-none focus:ring-2 focus:ring-slate-900 focus:ring-offset-2"
                      aria-label={`View ${job.title || 'job'}`}
                    >
                      View role
                      <ArrowRightIcon className="h-4 w-4" aria-hidden="true" />
                    </Link>
                  </div>
                </li>
              );
            })}
          </ul>
        </section>
      )}
    </main>
  );
};

export default SavedJobsPage;

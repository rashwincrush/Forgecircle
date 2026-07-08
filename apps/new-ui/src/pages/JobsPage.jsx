import { useState, useEffect, useCallback } from 'react';
import { supabase } from '@/lib/supabase';
import { useAuth } from '@/contexts/AuthContext';
import { MapPin, DollarSign, Clock, Search, Bookmark, BookmarkCheck, Send, CheckCircle } from 'lucide-react';
import { ListSkeleton } from '@/components/Skeletons';
import EmptyState from '@/components/EmptyState';
import { useToast } from '@/components/Toast';

export default function JobsPage() {
  const { user } = useAuth();
  const toast = useToast();
  const [jobs, setJobs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [search, setSearch] = useState('');
  const [jobType, setJobType] = useState('');
  const [savedJobs, setSavedJobs] = useState({});
  const [appliedJobs, setAppliedJobs] = useState({});
  const [actionLoading, setActionLoading] = useState({});

  const fetchJobs = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('jobs')
        .select('id, title, company_name, location, job_type, description, salary_range, expires_at, created_at')
        .eq('is_active', true)
        .order('created_at', { ascending: false });

      if (search) {
        query = query.or(`title.ilike.%${search}%,company_name.ilike.%${search}%`);
      }
      if (jobType) {
        query = query.eq('job_type', jobType);
      }

      const { data, err } = await query.limit(30);
      if (err) throw err;
      setJobs(data || []);

      if (user && data?.length > 0) {
        const jobIds = data.map((j) => j.id);
        const { data: bookmarks } = await supabase
          .from('job_bookmarks')
          .select('job_id')
          .eq('user_id', user.id)
          .in('job_id', jobIds);
        const savedMap = {};
        (bookmarks || []).forEach((b) => { savedMap[b.job_id] = true; });
        setSavedJobs(savedMap);

        const { data: apps } = await supabase
          .from('job_applications')
          .select('job_id, status')
          .eq('applicant_id', user.id)
          .in('job_id', jobIds);
        const appliedMap = {};
        (apps || []).forEach((a) => { appliedMap[a.job_id] = a.status; });
        setAppliedJobs(appliedMap);
      }
    } catch (e) {
      setError(e.message || 'Failed to load jobs');
    } finally {
      setLoading(false);
    }
  }, [search, jobType, user]);

  useEffect(() => {
    const timer = setTimeout(fetchJobs, 300);
    return () => clearTimeout(timer);
  }, [fetchJobs]);

  const handleSave = async (jobId) => {
    if (!user) return;
    const prevSaved = savedJobs[jobId];
    setActionLoading({ ...actionLoading, [`save-${jobId}`]: true });
    setError(null);
    try {
      if (savedJobs[jobId]) {
        setSavedJobs({ ...savedJobs, [jobId]: false });
        const { err } = await supabase
          .from('job_bookmarks')
          .delete()
          .eq('job_id', jobId)
          .eq('user_id', user.id);
        if (err) {
          setSavedJobs({ ...savedJobs, [jobId]: prevSaved });
          throw err;
        }
        toast.success('Bookmark removed');
      } else {
        const job = jobs.find((j) => j.id === jobId);
        if (job?.expires_at && new Date(job.expires_at) < new Date()) {
          toast.warning('Cannot bookmark an expired job posting.');
          return;
        }
        setSavedJobs({ ...savedJobs, [jobId]: true });
        const { err } = await supabase
          .from('job_bookmarks')
          .insert({ job_id: jobId, user_id: user.id });
        if (err) {
          setSavedJobs({ ...savedJobs, [jobId]: prevSaved });
          throw err;
        }
        toast.success('Job saved!');
      }
    } catch (e) {
      setError(e.message || 'Failed to update bookmark');
      toast.error('Failed to update bookmark');
    } finally {
      setActionLoading({ ...actionLoading, [`save-${jobId}`]: false });
    }
  };

  const handleApply = async (jobId) => {
    if (!user) return;
    if (appliedJobs[jobId]) {
      toast.warning('You have already applied to this job.');
      return;
    }
    setActionLoading({ ...actionLoading, [`apply-${jobId}`]: true });
    setError(null);
    try {
      const job = jobs.find((j) => j.id === jobId);
      if (job?.expires_at) {
        const expiry = new Date(job.expires_at);
        if (expiry < new Date()) {
          toast.warning('This job posting has expired.');
          return;
        }
      }
      const { data: jobCheck, err: jobErr } = await supabase
        .from('jobs')
        .select('is_active')
        .eq('id', jobId)
        .maybeSingle();
      if (jobErr) throw jobErr;
      if (jobCheck && jobCheck.is_active === false) {
        toast.warning('This job is no longer active.');
        return;
      }
      const { data: existing, err: checkErr } = await supabase
        .from('job_applications')
        .select('id')
        .eq('job_id', jobId)
        .eq('applicant_id', user.id)
        .maybeSingle();
      if (checkErr) throw checkErr;
      if (existing) {
        toast.warning('You have already applied to this job.');
        setAppliedJobs({ ...appliedJobs, [jobId]: 'pending' });
        return;
      }
      const prevApplied = appliedJobs[jobId];
      setAppliedJobs({ ...appliedJobs, [jobId]: 'pending' });
      const { err } = await supabase
        .from('job_applications')
        .insert({
          job_id: jobId,
          applicant_id: user.id,
          status: 'pending',
          submitted_at: new Date().toISOString(),
        });
      if (err) {
        setAppliedJobs({ ...appliedJobs, [jobId]: prevApplied });
        throw err;
      }
      toast.success('Application submitted!');
    } catch (e) {
      setError(e.message || 'Failed to submit application');
      toast.error('Failed to submit application');
    } finally {
      setActionLoading({ ...actionLoading, [`apply-${jobId}`]: false });
    }
  };

  const formatDate = (dateStr) => {
    if (!dateStr) return '';
    return new Date(dateStr).toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
  };

  const jobTypes = ['Full-time', 'Part-time', 'Contract', 'Internship', 'Remote'];

  return (
    <div>
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-gray-900">Job Board</h1>
        <p className="mt-1 text-sm text-gray-600">Exclusive opportunities for alumni</p>
      </div>

      <div className="mb-6 grid grid-cols-1 gap-4 sm:grid-cols-2">
        <div className="relative">
          <Search className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
          <input
            type="text"
            maxLength={100}
            placeholder="Search jobs or companies..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full rounded-lg border border-gray-300 py-2 pl-10 pr-3 text-sm focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
          />
        </div>
        <select
          value={jobType}
          onChange={(e) => setJobType(e.target.value)}
          className="rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
        >
          <option value="">All types</option>
          {jobTypes.map((t) => (
            <option key={t} value={t}>{t}</option>
          ))}
        </select>
      </div>

      {error && <div className="mb-4 rounded-lg bg-red-50 p-3 text-sm text-red-700">{error}</div>}

      {loading ? (
        <ListSkeleton count={4} />
      ) : jobs.length === 0 ? (
        <EmptyState
          type="jobs"
          title="No jobs found"
          message="Try adjusting your search or filters to find job openings."
        />
      ) : (
        <div className="space-y-4">
          {jobs.map((job) => {
            const isSaved = savedJobs[job.id];
            const appliedStatus = appliedJobs[job.id];
            const isApplied = !!appliedStatus;
            return (
              <div
                key={job.id}
                className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm transition hover:shadow-md"
              >
                <div className="flex items-start justify-between">
                  <div className="flex-1">
                    <h3 className="text-lg font-semibold text-gray-900">{job.title}</h3>
                    <p className="mt-1 text-sm font-medium text-brand-600">{job.company_name}</p>
                  </div>
                  {job.job_type && (
                    <span className="rounded-full bg-brand-50 px-2.5 py-0.5 text-xs font-medium text-brand-700">
                      {job.job_type}
                    </span>
                  )}
                </div>
                {job.description && (
                  <p className="mt-3 line-clamp-2 text-sm text-gray-600">{job.description}</p>
                )}
                <div className="mt-4 flex flex-wrap gap-4 text-sm text-gray-600">
                  {job.location && (
                    <div className="flex items-center gap-2">
                      <MapPin className="h-4 w-4 text-gray-400" />
                      <span>{job.location}</span>
                    </div>
                  )}
                  {job.salary_range && (
                    <div className="flex items-center gap-2">
                      <DollarSign className="h-4 w-4 text-gray-400" />
                      <span>{job.salary_range}</span>
                    </div>
                  )}
                  {job.expires_at && (
                    <div className="flex items-center gap-2">
                      <Clock className="h-4 w-4 text-gray-400" />
                      <span>Apply by {formatDate(job.expires_at)}</span>
                    </div>
                  )}
                </div>
                <div className="mt-4 flex gap-3">
                  {isApplied ? (
                    <div className="flex items-center gap-2 rounded-lg bg-green-50 px-4 py-2 text-sm font-semibold text-green-700">
                      <CheckCircle className="h-4 w-4" />
                      Applied ({appliedStatus})
                    </div>
                  ) : (
                    <button
                      onClick={() => handleApply(job.id)}
                      disabled={actionLoading[`apply-${job.id}`]}
                      aria-label={`Apply to ${job.title} at ${job.company_name}`}
                      className="flex items-center gap-2 rounded-lg bg-brand-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-brand-700 disabled:opacity-60"
                    >
                      <Send className="h-4 w-4" />
                      {actionLoading[`apply-${job.id}`] ? 'Applying...' : 'Apply Now'}
                    </button>
                  )}
                  <button
                    onClick={() => handleSave(job.id)}
                    disabled={actionLoading[`save-${job.id}`]}
                    aria-label={isSaved ? `Remove bookmark for ${job.title}` : `Bookmark ${job.title}`}
                    className={`flex items-center gap-2 rounded-lg border px-4 py-2 text-sm font-medium transition disabled:opacity-60 ${
                      isSaved
                        ? 'border-brand-300 bg-brand-50 text-brand-700'
                        : 'border-gray-300 text-gray-600 hover:bg-gray-50'
                    }`}
                  >
                    {isSaved ? <BookmarkCheck className="h-4 w-4" /> : <Bookmark className="h-4 w-4" />}
                    {isSaved ? 'Saved' : 'Save'}
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}

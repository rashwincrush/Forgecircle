import React, { useState, useEffect, useCallback } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toFriendlyToast } from '../../utils/errors';
import { toast } from 'react-hot-toast';
import { LoadingSpinner, EmptyState } from '../shared/ListStates';
import { ErrorBoundary } from '../shared/ErrorBoundary';

// Pipeline stages in order — includes rejected and withdrawn for full visibility
const PIPELINE_STAGES = [
  { key: 'submitted', label: 'New', color: '#4165E1', bg: '#EEF3FF' },
  { key: 'under_review', label: 'Under Review', color: '#2563EB', bg: '#DBEAFE' },
  { key: 'shortlisted', label: 'Shortlisted', color: '#F59E0B', bg: '#FEF3C7' },
  { key: 'interviewing', label: 'Interview', color: '#459B6E', bg: '#DCFCE7' },
  { key: 'offered', label: 'Offer', color: '#2563EB', bg: '#DBEAFE' },
  { key: 'hired', label: 'Hired', color: '#459B6E', bg: '#DCFCE7' },
  { key: 'rejected', label: 'Rejected', color: '#991B1B', bg: '#FEE2E2' },
  { key: 'withdrawn', label: 'Withdrawn', color: '#6B7280', bg: '#F3F4F6' },
];

// ─── Candidate Card ───
const CandidateCard = ({ applicant, onMove, onview }) => {
  const initials = (applicant.applicant_name || '?').charAt(0).toUpperCase();
  return (
    <div
      className="fc-card p-3 mb-3 cursor-pointer hover:shadow-md transition-shadow"
      onClick={() => onview(applicant)}
    >
      <div className="flex items-center gap-2 mb-2">
        <div
          className="w-8 h-8 rounded-full flex items-center justify-center text-white text-xs font-bold flex-shrink-0"
          style={{ background: 'var(--fc-accent-teal, #55B5A6)' }}
        >
          {initials}
        </div>
        <div className="min-w-0 flex-1">
          <p className="text-sm font-semibold fc-heading truncate">
            {applicant.applicant_name || 'Unknown'}
          </p>
          <p className="text-xs fc-muted truncate">{applicant.job_title}</p>
        </div>
      </div>
      {applicant.experience && (
        <span
          className="inline-block text-xs px-2 py-1 rounded-lg"
          style={{ background: 'var(--fc-surface-soft)' }}
        >
          {applicant.experience}
        </span>
      )}
      {/* Move buttons */}
      <div className="flex gap-1 mt-2">
        <button
          onClick={(e) => { e.stopPropagation(); onMove(applicant, 'prev'); }}
          className="text-xs fc-muted hover:fc-heading px-1"
          title="Move to previous stage"
        >
          ←
        </button>
        <button
          onClick={(e) => { e.stopPropagation(); onMove(applicant, 'next'); }}
          className="text-xs fc-muted hover:fc-heading px-1 ml-auto"
          title="Move to next stage"
        >
          →
        </button>
      </div>
    </div>
  );
};

// ─── Kanban Column ───
const KanbanColumn = ({ stage, applicants, onMove, onView }) => (
  <div className="flex flex-col min-w-[220px] w-[240px]">
    {/* Column header */}
    <div
      className="rounded-xl px-3 py-2 mb-3 flex items-center justify-between"
      style={{ background: stage.bg }}
    >
      <span className="text-sm font-bold fc-heading">{stage.label}</span>
      <span
        className="fc-pill text-xs font-bold"
        style={{ background: stage.color, color: '#fff' }}
      >
        {applicants.length}
      </span>
    </div>
    {/* Cards */}
    <div className="flex-1 overflow-y-auto">
      {applicants.length === 0 ? (
        <div className="text-center py-8 text-xs fc-muted">No candidates</div>
      ) : (
        applicants.map((a) => (
          <CandidateCard
            key={a.id}
            applicant={a}
            onMove={onMove}
            onview={onView}
          />
        ))
      )}
    </div>
  </div>
);

// ─── Main CandidatePipeline ───
const CandidatePipeline = () => {
  const { user, profile } = useAuth();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(true);
  const [applicants, setApplicants] = useState([]);
  const [jobFilter, setJobFilter] = useState('all');
  const [jobs, setJobs] = useState([]);

  const employerId = user?.id;

  const fetchPipelineData = useCallback(async () => {
    if (!employerId) return;
    setLoading(true);
    try {
      // Fetch employer's jobs
      const { data: employerJobs, error: jobsError } = await supabase
        .from('jobs')
        .select('id, title')
        .or(`posted_by.eq.${employerId},created_by.eq.${employerId},user_id.eq.${employerId}`)
        .order('created_at', { ascending: false });

      if (jobsError) throw jobsError;

      const allJobs = employerJobs || [];
      setJobs(allJobs);
      const jobIds = allJobs.map(j => j.id);

      if (jobIds.length === 0) {
        setApplicants([]);
        return;
      }

      // Fetch all applications for these jobs
      const { data: apps, error: appsError } = await supabase
        .from('job_applications')
        .select(`
          id,
          job_id,
          applicant_id,
          status,
          created_at,
          profiles:applicant_id(full_name, first_name, last_name),
          jobs:job_id(title)
        `)
        .in('job_id', jobIds)
        .order('created_at', { ascending: false });

      if (appsError) throw appsError;

      const mapped = (apps || []).map(a => ({
        id: a.id,
        job_id: a.job_id,
        applicant_name: a.profiles?.full_name ||
          [a.profiles?.first_name, a.profiles?.last_name].filter(Boolean).join(' ') ||
          'Candidate',
        job_title: a.jobs?.title || 'Unknown position',
        status: a.status || 'submitted',
        experience: null,
      }));

      setApplicants(mapped);
    } catch (err) {
      logger.error('CandidatePipeline: Failed to fetch:', err);
      toFriendlyToast(toast, err, 'Failed to load candidate pipeline.');
    } finally {
      setLoading(false);
    }
  }, [employerId]);

  useEffect(() => {
    fetchPipelineData();
  }, [fetchPipelineData]);

  const handleMove = async (applicant, direction) => {
    const currentIdx = PIPELINE_STAGES.findIndex(s => s.key === applicant.status);
    if (currentIdx === -1) return;
    const newIdx = direction === 'next' ? currentIdx + 1 : currentIdx - 1;
    if (newIdx < 0 || newIdx >= PIPELINE_STAGES.length) return;
    const newStatus = PIPELINE_STAGES[newIdx].key;

    // Optimistic update
    setApplicants(prev => prev.map(a =>
      a.id === applicant.id ? { ...a, status: newStatus } : a
    ));

    try {
      // Use set_application_status RPC for audit trail (status_changed_by, last_status_changed_at)
      const { error } = await supabase.rpc('set_application_status', {
        p_application_id: applicant.id,
        p_status: newStatus,
        p_notes: null,
      });

      if (error) throw error;
      toast.success(`Moved to ${PIPELINE_STAGES[newIdx].label}`);
    } catch (err) {
      logger.error('Failed to update applicant status:', err);
      // Revert
      setApplicants(prev => prev.map(a =>
        a.id === applicant.id ? { ...a, status: applicant.status } : a
      ));
      toFriendlyToast(toast, err, 'Failed to move candidate.');
    }
  };

  const handleView = (applicant) => {
    navigate(`/jobs/${applicant.job_id}/applicants/${applicant.applicant_id}`);
  };

  // Filter applicants by job
  const filteredApplicants = jobFilter === 'all'
    ? applicants
    : applicants.filter(a => a.job_id === jobFilter);

  // Group by stage
  const grouped = PIPELINE_STAGES.map(stage => ({
    ...stage,
    applicants: filteredApplicants.filter(a => a.status === stage.key),
  }));

  if (loading) return <LoadingSpinner message="Loading candidate pipeline..." />;

  return (
    <ErrorBoundary>
      <div className="max-w-7xl mx-auto px-4 py-6">
        {/* Breadcrumb */}
        <p className="text-sm fc-muted mb-2">Opportunities / Applicants</p>
        <h1 className="text-3xl sm:text-4xl font-bold fc-heading tracking-tight">
          Candidate Pipeline
        </h1>
        <p className="text-base fc-body mt-2">
          Kanban view — move candidates between stages as they progress
        </p>

        {/* Filter bar */}
        <div className="fc-card p-3 mt-6 flex flex-wrap items-center gap-3">
          <span className="text-sm font-semibold fc-heading">Job:</span>
          <select
            value={jobFilter}
            onChange={(e) => setJobFilter(e.target.value)}
            className="fc-input text-sm"
          >
            <option value="all">All open jobs</option>
            {jobs.map(j => (
              <option key={j.id} value={j.id}>{j.title}</option>
            ))}
          </select>
          <span className="text-sm fc-muted ml-auto">
            {filteredApplicants.length} candidate{filteredApplicants.length !== 1 ? 's' : ''}
          </span>
        </div>

        {/* Kanban board or empty state */}
        {filteredApplicants.length === 0 ? (
          <div className="mt-6">
            <EmptyState
              iconType="jobs"
              title={jobs.length === 0 ? "No job postings yet" : "No applicants yet"}
              description={jobs.length === 0
                ? "Create your first job posting to attract top alumni talent."
                : "Your job is live! Applicants will appear here once they apply."}
              actionLabel={jobs.length === 0 ? "Post a Job" : "Manage Postings"}
              onAction={() => navigate(jobs.length === 0 ? '/jobs/post' : '/jobs/manage')}
            />
          </div>
        ) : (
          <div className="flex gap-3 mt-6 overflow-x-auto pb-4">
            {grouped.map(stage => (
              <KanbanColumn
                key={stage.key}
                stage={stage}
                applicants={stage.applicants}
                onMove={handleMove}
                onView={handleView}
              />
            ))}
          </div>
        )}
      </div>
    </ErrorBoundary>
  );
};

export default CandidatePipeline;

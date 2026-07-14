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
const DEFAULT_PIPELINE_STAGES = [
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
const CandidateCard = ({ applicant, onMove, onview, onDragStart, onDragEnd, isDragging }) => {
  const initials = (applicant.applicant_name || '?').charAt(0).toUpperCase();
  return (
    <div
      className={`fc-card p-3 mb-3 cursor-pointer hover:shadow-md transition-shadow ${isDragging ? 'opacity-50' : ''}`}
      onClick={() => onview(applicant)}
      draggable
      onDragStart={(e) => onDragStart(e, applicant)}
      onDragEnd={onDragEnd}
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
      {/* Move buttons (fallback for non-drag users) */}
      <div className="flex gap-1 mt-2">
        <button
          onClick={(e) => { e.stopPropagation(); onMove(applicant, 'prev'); }}
          className="text-xs fc-muted hover:fc-heading px-1"
          title="Move to previous stage"
        >
          ←
        </button>
        <span className="text-xs fc-muted px-1 select-none">Drag to move</span>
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
const KanbanColumn = ({ stage, applicants, onMove, onView, onDragStart, onDragEnd, onDrop, isDragOver, draggingId }) => {
  const [isOver, setIsOver] = useState(false);
  return (
    <div
      className={`flex flex-col min-w-[220px] w-[240px] transition-colors rounded-xl ${(isOver || isDragOver) ? 'ring-2 ring-blue-400 bg-blue-50' : ''}`}
      onDragOver={(e) => { e.preventDefault(); e.dataTransfer.dropEffect = 'move'; setIsOver(true); }}
      onDragLeave={() => setIsOver(false)}
      onDrop={(e) => { e.preventDefault(); setIsOver(false); onDrop(e, stage.key); }}
    >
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
      <div className="flex-1 overflow-y-auto min-h-[100px]">
        {applicants.length === 0 ? (
          <div className="text-center py-8 text-xs fc-muted">No candidates</div>
        ) : (
          applicants.map((a) => (
            <CandidateCard
              key={a.id}
              applicant={a}
              onMove={onMove}
              onview={onView}
              onDragStart={onDragStart}
              onDragEnd={onDragEnd}
              isDragging={draggingId === a.id}
            />
          ))
        )}
      </div>
    </div>
  );
};

// ─── Main CandidatePipeline ───
const CandidatePipeline = () => {
  const { user, profile } = useAuth();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(true);
  const [applicants, setApplicants] = useState([]);
  const [jobFilter, setJobFilter] = useState('all');
  const [jobs, setJobs] = useState([]);
  const [draggingApplicant, setDraggingApplicant] = useState(null);
  const [draggingId, setDraggingId] = useState(null);
  const [pipelineStages, setPipelineStages] = useState(DEFAULT_PIPELINE_STAGES);
  const [showStageConfig, setShowStageConfig] = useState(false);
  const [companyId, setCompanyId] = useState(null);

  const employerId = user?.id;

  // Use dynamic pipeline stages (custom or default)
  const PIPELINE_STAGES = pipelineStages;

  // ─── Drag and Drop Handlers ───
  const handleDragStart = (e, applicant) => {
    setDraggingApplicant(applicant);
    setDraggingId(applicant.id);
    e.dataTransfer.effectAllowed = 'move';
    e.dataTransfer.setData('text/plain', applicant.id);
  };

  const handleDragEnd = () => {
    setDraggingApplicant(null);
    setDraggingId(null);
  };

  const handleDrop = (e, targetStageKey) => {
    e.preventDefault();
    const applicant = draggingApplicant;
    setDraggingApplicant(null);
    setDraggingId(null);
    if (!applicant || applicant.status === targetStageKey) return;

    // Find target stage index for toast message
    const targetStage = PIPELINE_STAGES.find(s => s.key === targetStageKey);
    if (!targetStage) return;

    // Optimistic update
    setApplicants(prev => prev.map(a =>
      a.id === applicant.id ? { ...a, status: targetStageKey } : a
    ));

    // Persist via RPC
    supabase
      .rpc('set_application_status', {
        p_application_id: applicant.id,
        p_status: targetStageKey,
        p_notes: null,
      })
      .then(({ error }) => {
        if (error) {
          logger.error('DnD: Failed to update status:', error);
          // Revert
          setApplicants(prev => prev.map(a =>
            a.id === applicant.id ? { ...a, status: applicant.status } : a
          ));
          toFriendlyToast(toast, error, 'Failed to move candidate.');
        } else {
          toast.success(`Moved to ${targetStage.label}`);
        }
      });
  };

  const fetchPipelineData = useCallback(async () => {
    if (!employerId) return;
    setLoading(true);
    try {
      // Fetch employer's jobs (with company_id for custom stages)
      // E3 fix: Include co_owner_id so employers can see jobs created by
      // placement officers under their company (co-ownership model).
      const { data: employerJobs, error: jobsError } = await supabase
        .from('jobs')
        .select('id, title, company_id, co_owner_id')
        .or(`posted_by.eq.${employerId},created_by.eq.${employerId},user_id.eq.${employerId},co_owner_id.eq.${employerId}`)
        .order('created_at', { ascending: false });

      if (jobsError) throw jobsError;

      const allJobs = employerJobs || [];
      setJobs(allJobs);
      const jobIds = allJobs.map(j => j.id);

      // Try to load custom pipeline stages for the employer's company
      const firstCompanyId = allJobs.find(j => j.company_id)?.company_id;
      if (firstCompanyId) {
        setCompanyId(firstCompanyId);
        const { data: customStages, error: stagesError } = await supabase
          .from('employer_pipeline_stages')
          .select('stage_key, stage_label, stage_color, stage_bg, sort_order, is_terminal')
          .eq('company_id', firstCompanyId)
          .eq('is_active', true)
          .order('sort_order', { ascending: true });

        if (!stagesError && customStages && customStages.length > 0) {
          setPipelineStages(customStages.map(s => ({
            key: s.stage_key,
            label: s.stage_label,
            color: s.stage_color,
            bg: s.stage_bg,
          })));
        }
      }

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
          profiles:applicant_id(full_name, first_name, last_name, experience, headline),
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
        experience: a.profiles?.experience || a.profiles?.headline || null,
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
          <button
            onClick={() => setShowStageConfig(!showStageConfig)}
            className="text-xs font-semibold px-3 py-1.5 rounded-lg bg-[var(--fc-surface-soft)] hover:bg-[var(--fc-primary-soft)] transition-colors fc-body"
            title="Customize your pipeline stages"
          >
            Configure Stages
          </button>
        </div>

        {/* Stage Configuration Panel */}
        {showStageConfig && (
          <StageConfigPanel
            companyId={companyId}
            currentStages={pipelineStages}
            onSave={(newStages) => {
              setPipelineStages(newStages);
              setShowStageConfig(false);
            }}
            onClose={() => setShowStageConfig(false)}
          />
        )}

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
                onDragStart={handleDragStart}
                onDragEnd={handleDragEnd}
                onDrop={handleDrop}
                draggingId={draggingId}
              />
            ))}
          </div>
        )}
      </div>
    </ErrorBoundary>
  );
};

// ─── Stage Configuration Panel (C11) ───
const StageConfigPanel = ({ companyId, currentStages, onSave, onClose }) => {
  const [stages, setStages] = useState(currentStages);
  const [saving, setSaving] = useState(false);

  const handleAddStage = () => {
    const newKey = `custom_${Date.now()}`;
    setStages([...stages, {
      key: newKey,
      label: 'New Stage',
      color: '#6B7280',
      bg: '#F3F4F6',
    }]);
  };

  const handleRemoveStage = (idx) => {
    setStages(stages.filter((_, i) => i !== idx));
  };

  const handleStageChange = (idx, field, value) => {
    setStages(stages.map((s, i) => i === idx ? { ...s, [field]: value } : s));
  };

  const handleMoveStage = (idx, direction) => {
    const newIdx = direction === 'up' ? idx - 1 : idx + 1;
    if (newIdx < 0 || newIdx >= stages.length) return;
    const newStages = [...stages];
    [newStages[idx], newStages[newIdx]] = [newStages[newIdx], newStages[idx]];
    setStages(newStages);
  };

  const handleSave = async () => {
    if (!companyId) {
      toast.error('No company found. Post a job first to set up custom stages.');
      return;
    }
    setSaving(true);
    try {
      // Use the audited RPC wrapper for audit-log parity with other placement mutations
      const stagePayload = stages.map((s, idx) => ({
        stage_key: s.key,
        stage_label: s.label,
        stage_color: s.color,
        stage_bg: s.bg,
        sort_order: idx,
        is_terminal: false,
      }));

      const { data, error } = await supabase
        .rpc('save_employer_pipeline_stages', {
          p_company_id: companyId,
          p_stages: stagePayload,
        });

      if (error) throw error;

      if (data && data.success === false) {
        throw new Error(data.error || 'Failed to save pipeline stages');
      }

      toast.success('Pipeline stages saved successfully');
      onSave(stages);
    } catch (err) {
      logger.error('Failed to save pipeline stages:', err);
      toFriendlyToast(toast, err, 'Failed to save pipeline stages.');
    } finally {
      setSaving(false);
    }
  };

  const handleResetToDefault = () => {
    setStages(DEFAULT_PIPELINE_STAGES);
  };

  return (
    <div className="fc-card p-6 mt-4">
      <div className="flex items-center justify-between mb-4">
        <h3 className="text-lg font-bold fc-heading">Configure Pipeline Stages</h3>
        <button onClick={onClose} className="text-sm fc-muted hover:fc-heading">Close</button>
      </div>
      <p className="text-sm fc-muted mb-4">
        Customize the stages in your hiring pipeline. Changes apply to all jobs in your company.
      </p>

      <div className="space-y-2">
        {stages.map((stage, idx) => (
          <div key={idx} className="flex items-center gap-2 p-2 rounded-lg bg-[var(--fc-surface-soft)]">
            <div className="flex flex-col">
              <button
                onClick={() => handleMoveStage(idx, 'up')}
                disabled={idx === 0}
                className="text-xs fc-muted hover:fc-heading disabled:opacity-30"
              >
                ↑
              </button>
              <button
                onClick={() => handleMoveStage(idx, 'down')}
                disabled={idx === stages.length - 1}
                className="text-xs fc-muted hover:fc-heading disabled:opacity-30"
              >
                ↓
              </button>
            </div>
            <input
              type="color"
              value={stage.color}
              onChange={(e) => handleStageChange(idx, 'color', e.target.value)}
              className="w-8 h-8 rounded border border-gray-300 cursor-pointer"
              title="Stage color"
            />
            <input
              type="text"
              value={stage.label}
              onChange={(e) => handleStageChange(idx, 'label', e.target.value)}
              className="flex-1 px-2 py-1 text-sm border border-gray-300 rounded focus:ring-2 focus:ring-blue-500"
              placeholder="Stage name"
            />
            <input
              type="text"
              value={stage.key}
              onChange={(e) => handleStageChange(idx, 'key', e.target.value)}
              className="w-32 px-2 py-1 text-xs border border-gray-300 rounded focus:ring-2 focus:ring-blue-500"
              placeholder="stage_key"
            />
            <button
              onClick={() => handleRemoveStage(idx)}
              className="text-red-500 hover:text-red-700 text-sm"
              title="Remove stage"
            >
              ✕
            </button>
          </div>
        ))}
      </div>

      <div className="flex gap-3 mt-4">
        <button
          onClick={handleAddStage}
          className="text-sm font-semibold px-3 py-1.5 rounded-lg bg-[var(--fc-surface-soft)] hover:bg-[var(--fc-primary-soft)] transition-colors"
        >
          + Add Stage
        </button>
        <button
          onClick={handleResetToDefault}
          className="text-sm font-semibold px-3 py-1.5 rounded-lg bg-[var(--fc-surface-soft)] hover:bg-[var(--fc-primary-soft)] transition-colors"
        >
          Reset to Default
        </button>
        <button
          onClick={handleSave}
          disabled={saving}
          className="ml-auto text-sm font-semibold px-4 py-1.5 rounded-lg bg-blue-600 text-white hover:bg-blue-700 disabled:opacity-50"
        >
          {saving ? 'Saving...' : 'Save Stages'}
        </button>
      </div>
    </div>
  );
};

export default CandidatePipeline;
